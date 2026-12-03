-- =====================================================================
-- NovaQuest · Fase 2: clases, alumnado y progreso sincronizado
-- Proyecto Supabase de NovaRise. Ejecutar una vez en el SQL Editor.
-- Es idempotente: se puede volver a ejecutar sin perder datos.
--
-- Principios de privacidad (RGPD / COPPA):
--  * El alumnado NO tiene cuenta, correo ni contraseña. Solo un alias que
--    elige el docente y un código de alumno de 5 caracteres.
--  * El dispositivo del alumno recibe un token aleatorio; en la base de
--    datos solo se guarda su hash SHA-256.
--  * El progreso se limita a una lista cerrada de campos de juego y a 32 KB.
--  * Cada docente solo ve sus clases (Row Level Security).
--  * El alumnado nunca accede a tablas: solo a 4 funciones con permisos
--    mínimos (unirse, leer, guardar y salir).
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

-- ---------- utilidades ----------
create or replace function public.nq_random_code(n int)
returns text language plpgsql volatile
set search_path = public, extensions, pg_temp as $$
declare
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; -- sin I, O, 0, 1
  b bytea := gen_random_bytes(n);
  out text := '';
begin
  for i in 0..n-1 loop
    out := out || substr(alphabet, (get_byte(b, i) % 32) + 1, 1);
  end loop;
  return out;
end $$;

-- ---------- tablas ----------
create table if not exists public.nq_teachers (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 80),
  school text check (school is null or char_length(school) <= 120),
  terms_accepted_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.nq_classes (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null default auth.uid() references public.nq_teachers(user_id) on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  code text not null unique default public.nq_random_code(6) check (code ~ '^[A-HJ-NP-Z2-9]{6}$'),
  lang text not null default 'es' check (lang in ('es','en')),
  created_at timestamptz not null default now(),
  archived_at timestamptz
);
create index if not exists nq_classes_teacher_idx on public.nq_classes(teacher_id);

create table if not exists public.nq_students (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.nq_classes(id) on delete cascade,
  alias text not null check (char_length(btrim(alias)) between 1 and 24),
  student_code text not null default public.nq_random_code(5) check (student_code ~ '^[A-HJ-NP-Z2-9]{5}$'),
  age_band text not null default '8-9' check (age_band in ('6-7','8-9','10-12')),
  created_at timestamptz not null default now(),
  last_seen_at timestamptz,
  unique (class_id, student_code)
);
create index if not exists nq_students_class_idx on public.nq_students(class_id);

create table if not exists public.nq_devices (
  token_hash text primary key,
  student_id uuid not null references public.nq_students(id) on delete cascade,
  created_at timestamptz not null default now(),
  last_used_at timestamptz not null default now()
);
create index if not exists nq_devices_student_idx on public.nq_devices(student_id);

create table if not exists public.nq_progress (
  student_id uuid primary key references public.nq_students(id) on delete cascade,
  data jsonb not null default '{}'::jsonb check (octet_length(data::text) <= 32768),
  revision int not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.nq_join_failures (
  id bigserial primary key,
  class_code text not null,
  created_at timestamptz not null default now()
);
create index if not exists nq_join_failures_idx on public.nq_join_failures(class_code, created_at);

-- ---------- seguridad: RLS ----------
alter table public.nq_teachers      enable row level security;
alter table public.nq_classes       enable row level security;
alter table public.nq_students      enable row level security;
alter table public.nq_devices       enable row level security;
alter table public.nq_progress      enable row level security;
alter table public.nq_join_failures enable row level security;

drop policy if exists nq_teachers_self on public.nq_teachers;
create policy nq_teachers_self on public.nq_teachers for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists nq_classes_owner on public.nq_classes;
create policy nq_classes_owner on public.nq_classes for all to authenticated
  using (teacher_id = auth.uid()) with check (teacher_id = auth.uid());

drop policy if exists nq_students_owner on public.nq_students;
create policy nq_students_owner on public.nq_students for all to authenticated
  using (exists (select 1 from public.nq_classes c where c.id = class_id and c.teacher_id = auth.uid()))
  with check (exists (select 1 from public.nq_classes c where c.id = class_id and c.teacher_id = auth.uid()));

drop policy if exists nq_progress_owner_read on public.nq_progress;
create policy nq_progress_owner_read on public.nq_progress for select to authenticated
  using (exists (select 1 from public.nq_students s join public.nq_classes c on c.id = s.class_id
                 where s.id = student_id and c.teacher_id = auth.uid()));
-- nq_devices y nq_join_failures no tienen políticas: nadie accede directamente.

revoke all on public.nq_teachers, public.nq_classes, public.nq_students, public.nq_devices,
              public.nq_progress, public.nq_join_failures from anon;
revoke all on public.nq_devices, public.nq_join_failures from authenticated;
revoke all on public.nq_teachers, public.nq_classes, public.nq_students, public.nq_progress from authenticated;
grant select, insert, delete on public.nq_teachers, public.nq_classes, public.nq_students to authenticated;
grant update (display_name, school) on public.nq_teachers to authenticated;
grant update (name, lang, archived_at) on public.nq_classes to authenticated;
grant update (alias, age_band) on public.nq_students to authenticated;
grant select on public.nq_progress to authenticated;

-- Los códigos los genera siempre la base de datos (el docente no puede elegirlos).
create or replace function public.nq_assign_codes()
returns trigger language plpgsql
set search_path = public, extensions, pg_temp as $$
begin
  if tg_table_name = 'nq_classes' then
    loop
      new.code := public.nq_random_code(6);
      exit when not exists (select 1 from public.nq_classes where code = new.code);
    end loop;
  else
    loop
      new.student_code := public.nq_random_code(5);
      exit when not exists (select 1 from public.nq_students where class_id = new.class_id and student_code = new.student_code);
    end loop;
    new.alias := btrim(new.alias);
  end if;
  return new;
end $$;
drop trigger if exists nq_classes_code on public.nq_classes;
create trigger nq_classes_code before insert on public.nq_classes for each row execute function public.nq_assign_codes();
drop trigger if exists nq_students_code on public.nq_students;
create trigger nq_students_code before insert on public.nq_students for each row execute function public.nq_assign_codes();

-- ---------- funciones para el juego (alumnado, sin cuenta) ----------
create or replace function public.nq_device_student(p_token text)
returns uuid language sql stable security definer
set search_path = public, extensions, pg_temp as $$
  select student_id from public.nq_devices
  where p_token ~ '^[0-9a-f]{64}$' and token_hash = encode(digest(p_token, 'sha256'), 'hex')
$$;
revoke all on function public.nq_device_student(text) from public, anon, authenticated;

create or replace function public.nq_student_join(p_class_code text, p_student_code text)
returns jsonb language plpgsql volatile security definer
set search_path = public, extensions, pg_temp as $$
declare
  v_class public.nq_classes;
  v_student public.nq_students;
  v_token text;
  v_fail int;
  v_prog public.nq_progress;
begin
  p_class_code := upper(btrim(coalesce(p_class_code, '')));
  p_student_code := upper(btrim(coalesce(p_student_code, '')));
  if p_class_code !~ '^[A-HJ-NP-Z2-9]{6}$' or p_student_code !~ '^[A-HJ-NP-Z2-9]{5}$' then
    return jsonb_build_object('ok', false, 'error', 'format');
  end if;
  delete from public.nq_join_failures where created_at < now() - interval '1 day';
  select count(*) into v_fail from public.nq_join_failures
    where class_code = p_class_code and created_at > now() - interval '15 minutes';
  if v_fail >= 15 then
    return jsonb_build_object('ok', false, 'error', 'locked');
  end if;
  select * into v_class from public.nq_classes where code = p_class_code and archived_at is null;
  if v_class.id is not null then
    select * into v_student from public.nq_students where class_id = v_class.id and student_code = p_student_code;
  end if;
  if v_student.id is null then
    insert into public.nq_join_failures(class_code) values (p_class_code);
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  v_token := encode(gen_random_bytes(32), 'hex');
  insert into public.nq_devices(token_hash, student_id) values (encode(digest(v_token, 'sha256'), 'hex'), v_student.id);
  -- máximo 10 dispositivos por alumno: se olvidan los más antiguos
  delete from public.nq_devices where student_id = v_student.id and token_hash in (
    select token_hash from public.nq_devices where student_id = v_student.id order by last_used_at desc offset 10);
  update public.nq_students set last_seen_at = now() where id = v_student.id;
  select * into v_prog from public.nq_progress where student_id = v_student.id;
  return jsonb_build_object('ok', true, 'token', v_token, 'alias', v_student.alias, 'age_band', v_student.age_band,
    'class_name', v_class.name, 'lang', v_class.lang, 'progress', v_prog.data, 'revision', coalesce(v_prog.revision, 0));
end $$;

create or replace function public.nq_student_pull(p_token text)
returns jsonb language plpgsql volatile security definer
set search_path = public, extensions, pg_temp as $$
declare v_sid uuid; v_s public.nq_students; v_c public.nq_classes; v_prog public.nq_progress;
begin
  v_sid := public.nq_device_student(p_token);
  if v_sid is null then return jsonb_build_object('ok', false, 'error', 'unknown_device'); end if;
  select * into v_s from public.nq_students where id = v_sid;
  select * into v_c from public.nq_classes where id = v_s.class_id;
  if v_c.archived_at is not null then return jsonb_build_object('ok', false, 'error', 'archived'); end if;
  select * into v_prog from public.nq_progress where student_id = v_sid;
  update public.nq_devices set last_used_at = now() where student_id = v_sid and token_hash = encode(digest(p_token, 'sha256'), 'hex');
  return jsonb_build_object('ok', true, 'alias', v_s.alias, 'age_band', v_s.age_band, 'class_name', v_c.name,
    'progress', v_prog.data, 'revision', coalesce(v_prog.revision, 0));
end $$;

create or replace function public.nq_student_sync(p_token text, p_data jsonb)
returns jsonb language plpgsql volatile security definer
set search_path = public, extensions, pg_temp as $$
declare v_sid uuid; v_clean jsonb; v_rev int;
begin
  v_sid := public.nq_device_student(p_token);
  if v_sid is null then return jsonb_build_object('ok', false, 'error', 'unknown_device'); end if;
  if exists (select 1 from public.nq_students s join public.nq_classes c on c.id = s.class_id
             where s.id = v_sid and c.archived_at is not null) then
    return jsonb_build_object('ok', false, 'error', 'archived');
  end if;
  if p_data is null or jsonb_typeof(p_data) <> 'object' or octet_length(p_data::text) > 32768 then
    return jsonb_build_object('ok', false, 'error', 'invalid');
  end if;
  -- lista cerrada de campos de juego: nada de nombres, textos libres ni datos del dispositivo
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb) into v_clean
    from jsonb_each(p_data)
    where key in ('v','stats','mathBest','mathLvl','code','ach','parts','flags','coins','age','lang','reviewDue','lastActivity');
  insert into public.nq_progress(student_id, data, revision, updated_at) values (v_sid, v_clean, 1, now())
  on conflict (student_id) do update set data = excluded.data, revision = public.nq_progress.revision + 1, updated_at = now()
  returning revision into v_rev;
  update public.nq_devices set last_used_at = now() where student_id = v_sid and token_hash = encode(digest(p_token, 'sha256'), 'hex');
  update public.nq_students set last_seen_at = now() where id = v_sid;
  return jsonb_build_object('ok', true, 'revision', v_rev);
end $$;

create or replace function public.nq_student_leave(p_token text)
returns jsonb language plpgsql volatile security definer
set search_path = public, extensions, pg_temp as $$
begin
  if p_token ~ '^[0-9a-f]{64}$' then
    delete from public.nq_devices where token_hash = encode(digest(p_token, 'sha256'), 'hex');
  end if;
  return jsonb_build_object('ok', true);
end $$;

revoke all on function public.nq_student_join(text, text), public.nq_student_pull(text),
  public.nq_student_sync(text, jsonb), public.nq_student_leave(text) from public;
grant execute on function public.nq_student_join(text, text), public.nq_student_pull(text),
  public.nq_student_sync(text, jsonb), public.nq_student_leave(text) to anon, authenticated;
revoke all on function public.nq_random_code(int) from public, anon;
grant execute on function public.nq_random_code(int) to authenticated;

-- ---------- conservación de datos ----------
-- Borra alumnado sin actividad en 18 meses y clases archivadas hace más de 12 meses.
create or replace function public.nq_purge_inactive()
returns void language sql volatile security definer
set search_path = public, pg_temp as $$
  delete from public.nq_classes where archived_at < now() - interval '12 months';
  delete from public.nq_students where coalesce(last_seen_at, created_at) < now() - interval '18 months';
  delete from public.nq_devices where last_used_at < now() - interval '18 months';
$$;
revoke all on function public.nq_purge_inactive() from public, anon, authenticated;
-- Opcional (requiere la extensión pg_cron, en Database > Extensions):
-- select cron.schedule('nq-purge-inactive', '17 3 * * 0', 'select public.nq_purge_inactive()');
