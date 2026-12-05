-- Planeta Nova · Fase 3: tareas del docente, duelos de clase e informe semanal
-- Requiere haber ejecutado antes supabase/novaquest-fase2.sql.
-- Se puede ejecutar varias veces sin romper nada (idempotente).

-- ---------- tareas ----------
create table if not exists public.nq_assignments (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.nq_classes(id) on delete cascade,
  kind text not null check (kind in ('math','code')),
  target text not null check (target ~ '^[a-z0-9]{1,20}$'),
  goal smallint not null default 1 check (goal between 1 and 3),
  due_on date not null,
  created_at timestamptz not null default now()
);
create index if not exists nq_assignments_class_idx on public.nq_assignments(class_id, due_on);

-- ---------- duelos de clase ----------
create table if not exists public.nq_duels (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.nq_classes(id) on delete cascade,
  foe text not null check (foe in ('num','alg','med','esp','est','mix')),
  target_hits int not null check (target_hits between 3 and 2000),
  hits int not null default 0,
  started_at timestamptz not null default now(),
  ends_at timestamptz not null default now() + interval '15 minutes',
  ended_at timestamptz,
  check (ends_at > started_at and ends_at <= started_at + interval '2 hours')
);
create unique index if not exists nq_duels_one_active on public.nq_duels(class_id) where ended_at is null;

create table if not exists public.nq_duel_hits (
  duel_id uuid not null references public.nq_duels(id) on delete cascade,
  student_id uuid not null references public.nq_students(id) on delete cascade,
  hits int not null default 0,
  last_hit_at timestamptz not null default now(),
  primary key (duel_id, student_id)
);

-- ---------- informe semanal: copia del progreso al empezar cada semana ----------
alter table public.nq_progress add column if not exists week_key text;
alter table public.nq_progress add column if not exists week_base jsonb;

-- ---------- seguridad ----------
alter table public.nq_assignments enable row level security;
alter table public.nq_duels       enable row level security;
alter table public.nq_duel_hits   enable row level security;

drop policy if exists nq_assignments_owner on public.nq_assignments;
create policy nq_assignments_owner on public.nq_assignments for all to authenticated
  using (exists (select 1 from public.nq_classes c where c.id = class_id and c.teacher_id = auth.uid()))
  with check (exists (select 1 from public.nq_classes c where c.id = class_id and c.teacher_id = auth.uid()));

drop policy if exists nq_duels_owner on public.nq_duels;
create policy nq_duels_owner on public.nq_duels for all to authenticated
  using (exists (select 1 from public.nq_classes c where c.id = class_id and c.teacher_id = auth.uid()))
  with check (exists (select 1 from public.nq_classes c where c.id = class_id and c.teacher_id = auth.uid()));

drop policy if exists nq_duel_hits_owner_read on public.nq_duel_hits;
create policy nq_duel_hits_owner_read on public.nq_duel_hits for select to authenticated
  using (exists (select 1 from public.nq_duels d join public.nq_classes c on c.id = d.class_id
                 where d.id = duel_id and c.teacher_id = auth.uid()));

revoke all on public.nq_assignments, public.nq_duels, public.nq_duel_hits from anon, authenticated;
grant select, insert, delete on public.nq_assignments to authenticated;
grant update (goal, due_on) on public.nq_assignments to authenticated;
grant select, insert on public.nq_duels to authenticated;
grant update (ended_at) on public.nq_duels to authenticated;
grant select on public.nq_duel_hits to authenticated;

-- El número de golpes del duelo solo lo cambia el servidor
create or replace function public.nq_duels_guard()
returns trigger language plpgsql
set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' then
    new.hits := 0; new.started_at := now(); new.ended_at := null;
    if new.ends_at is null or new.ends_at <= now() or new.ends_at > now() + interval '2 hours' then
      new.ends_at := now() + interval '15 minutes';
    end if;
  end if;
  return new;
end $$;
drop trigger if exists nq_duels_guard on public.nq_duels;
create trigger nq_duels_guard before insert on public.nq_duels for each row execute function public.nq_duels_guard();

-- ---------- funciones para el alumnado (con el token del dispositivo) ----------
create or replace function public.nq_student_tasks(p_token text)
returns jsonb language plpgsql stable security definer
set search_path = public, extensions, pg_temp as $$
declare v_sid uuid; v_cid uuid; v_tasks jsonb; v_duel jsonb;
begin
  v_sid := public.nq_device_student(p_token);
  if v_sid is null then return jsonb_build_object('ok', false, 'error', 'unknown_device'); end if;
  select s.class_id into v_cid from public.nq_students s join public.nq_classes c on c.id = s.class_id
    where s.id = v_sid and c.archived_at is null;
  if v_cid is null then return jsonb_build_object('ok', false, 'error', 'archived'); end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'kind', a.kind, 'target', a.target, 'goal', a.goal, 'due_on', a.due_on)
         order by a.due_on, a.created_at), '[]'::jsonb) into v_tasks
    from public.nq_assignments a where a.class_id = v_cid and a.due_on >= current_date - 7;
  select jsonb_build_object('id', d.id, 'foe', d.foe, 'target_hits', d.target_hits, 'hits', d.hits, 'ends_at', d.ends_at,
           'mine', coalesce((select h.hits from public.nq_duel_hits h where h.duel_id = d.id and h.student_id = v_sid), 0))
    into v_duel
    from public.nq_duels d where d.class_id = v_cid and d.ended_at is null and d.ends_at > now();
  return jsonb_build_object('ok', true, 'tasks', v_tasks, 'duel', v_duel);
end $$;

create or replace function public.nq_duel_hit(p_token text, p_duel uuid)
returns jsonb language plpgsql volatile security definer
set search_path = public, extensions, pg_temp as $$
declare v_sid uuid; v_d public.nq_duels; v_last timestamptz;
begin
  v_sid := public.nq_device_student(p_token);
  if v_sid is null then return jsonb_build_object('ok', false, 'error', 'unknown_device'); end if;
  select d.* into v_d from public.nq_duels d join public.nq_students s on s.class_id = d.class_id
    where d.id = p_duel and s.id = v_sid for update of d;
  if v_d.id is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if v_d.ended_at is not null or v_d.ends_at <= now() then
    return jsonb_build_object('ok', false, 'error', 'over', 'hits', v_d.hits, 'target_hits', v_d.target_hits);
  end if;
  select last_hit_at into v_last from public.nq_duel_hits where duel_id = v_d.id and student_id = v_sid;
  -- como máximo un golpe cada 2 segundos por alumno
  if v_last is not null and v_last > now() - interval '2 seconds' then
    return jsonb_build_object('ok', false, 'error', 'too_fast', 'hits', v_d.hits, 'target_hits', v_d.target_hits);
  end if;
  insert into public.nq_duel_hits(duel_id, student_id, hits, last_hit_at) values (v_d.id, v_sid, 1, now())
  on conflict (duel_id, student_id) do update set hits = public.nq_duel_hits.hits + 1, last_hit_at = now();
  update public.nq_duels set hits = hits + 1,
         ended_at = case when hits + 1 >= target_hits then now() else null end
   where id = v_d.id returning * into v_d;
  return jsonb_build_object('ok', true, 'hits', v_d.hits, 'target_hits', v_d.target_hits, 'done', v_d.ended_at is not null);
end $$;

-- Sincronizar progreso: igual que en la fase 2, y además guarda una copia del progreso
-- al empezar cada semana (lunes) para que el informe semanal pueda calcular lo nuevo.
create or replace function public.nq_student_sync(p_token text, p_data jsonb)
returns jsonb language plpgsql volatile security definer
set search_path = public, extensions, pg_temp as $$
declare v_sid uuid; v_clean jsonb; v_rev int; v_week text := to_char(now(), 'IYYY-IW');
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
  insert into public.nq_progress(student_id, data, revision, updated_at, week_key, week_base)
    values (v_sid, v_clean, 1, now(), v_week, '{}'::jsonb)
  on conflict (student_id) do update set
    week_base = case when public.nq_progress.week_key is distinct from v_week then public.nq_progress.data else public.nq_progress.week_base end,
    week_key = v_week,
    data = excluded.data, revision = public.nq_progress.revision + 1, updated_at = now()
  returning revision into v_rev;
  update public.nq_devices set last_used_at = now() where student_id = v_sid and token_hash = encode(digest(p_token, 'sha256'), 'hex');
  update public.nq_students set last_seen_at = now() where id = v_sid;
  return jsonb_build_object('ok', true, 'revision', v_rev);
end $$;

revoke all on function public.nq_student_tasks(text) from public;
revoke all on function public.nq_duel_hit(text, uuid) from public;
revoke all on function public.nq_student_sync(text, jsonb) from public;
grant execute on function public.nq_student_tasks(text) to anon, authenticated;
grant execute on function public.nq_duel_hit(text, uuid) to anon, authenticated;
grant execute on function public.nq_student_sync(text, jsonb) to anon, authenticated;

-- Limpieza: los duelos terminados se borran a los 30 días
create or replace function public.nq_purge_inactive()
returns void language sql volatile security definer
set search_path = public, pg_temp as $$
  delete from public.nq_classes where archived_at < now() - interval '12 months';
  delete from public.nq_students where coalesce(last_seen_at, created_at) < now() - interval '18 months';
  delete from public.nq_devices where last_used_at < now() - interval '18 months';
  delete from public.nq_duels where coalesce(ended_at, ends_at) < now() - interval '30 days';
  delete from public.nq_assignments where due_on < current_date - 365;
$$;
revoke all on function public.nq_purge_inactive() from public, anon, authenticated;
