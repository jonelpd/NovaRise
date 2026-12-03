-- NovaQuest · Fase 2: pruebas de seguridad de la base de datos (se ejecutan en CI con PostgreSQL)
\set ON_ERROR_STOP 1
insert into auth.users values ('11111111-1111-1111-1111-111111111111','a@x.es'),('22222222-2222-2222-2222-222222222222','b@x.es');
create table public.t_state(k text primary key, v text); grant all on public.t_state to anon, authenticated;

-- Docente A crea clase y alumnado; los códigos los impone la base de datos
set role authenticated; set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
insert into nq_teachers(user_id,display_name) values (auth.uid(),'Ana');
insert into nq_classes(name,code) values ('3A','AAAAAA');
insert into nq_students(class_id,alias,student_code) select id,'  Lucía ','ZZZZZ' from nq_classes;
do $$ begin
  assert (select code from nq_classes) <> 'AAAAAA' and (select code from nq_classes) ~ '^[A-HJ-NP-Z2-9]{6}$', 'el docente no debe elegir el código de clase';
  assert (select student_code from nq_students) <> 'ZZZZZ', 'el docente no debe elegir el código de alumno';
  assert (select alias from nq_students) = 'Lucía', 'el alias se recorta';
end $$;
insert into t_state select 'cc',code from nq_classes; insert into t_state select 'sc',student_code from nq_students;

-- Docente B no ve ni modifica nada de A
set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
insert into nq_teachers(user_id,display_name) values (auth.uid(),'Bea');
update nq_students set alias='hack';
do $$ begin assert (select count(*) from nq_classes)=0 and (select count(*) from nq_students)=0, 'B no debe ver clases ajenas'; end $$;
reset role;
do $$ begin assert (select alias from nq_students)='Lucía', 'B no debe poder modificar alumnado ajeno'; end $$;

-- Alumnado (anon): sin acceso a tablas, solo funciones
set role anon;
do $$ begin
  begin perform 1 from nq_students; raise exception 'anon no debe leer tablas'; exception when insufficient_privilege then null; end;
  begin perform public.nq_purge_inactive(); raise exception 'anon no debe purgar'; exception when insufficient_privilege then null; end;
  assert nq_student_join('XXXXXX','YYYYY')->>'error'='not_found';
  assert nq_student_join('abc','x')->>'error'='format';
end $$;
insert into t_state select 'tok', nq_student_join(lower((select v from t_state where k='cc')),(select v from t_state where k='sc'))->>'token';
do $$ declare tok text := (select v from t_state where k='tok'); begin
  assert tok ~ '^[0-9a-f]{64}$', 'unirse devuelve un token';
  assert (nq_student_sync(tok,'{"v":1,"stats":{"ok":5,"total":7},"name":"Lucía Pérez","email":"x@y.z"}')->>'ok')::boolean;
  assert (nq_student_sync(tok,'{"v":1,"stats":{"ok":6,"total":8}}')->>'revision')::int = 2;
  assert nq_student_pull(tok)->'progress'->'stats'->>'total' = '8';
  assert nq_student_sync(repeat('a',64),'{}')->>'error'='unknown_device';
  assert nq_student_sync(tok,'[1,2]')->>'error'='invalid';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from nq_progress where data ? 'name' or data ? 'email'), 'no se guardan campos fuera de la lista';
  assert not exists (select 1 from nq_devices where token_hash = (select v from t_state where k='tok')), 'el token no se guarda en claro';
end $$;

-- Docente A lee el progreso pero no lo modifica; B no lo ve
set role authenticated; set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
do $$ begin
  assert (select count(*) from nq_progress)=1, 'A ve el progreso de su clase';
  begin update nq_progress set revision=99; raise exception 'A no debe escribir progreso'; exception when insufficient_privilege then null; end;
  begin update nq_classes set code='BBBBBB'; raise exception 'A no debe cambiar el código'; exception when insufficient_privilege then null; end;
  begin perform 1 from nq_devices; raise exception 'A no debe ver dispositivos'; exception when insufficient_privilege then null; end;
end $$;
set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
do $$ begin assert (select count(*) from nq_progress)=0, 'B no ve progreso ajeno'; end $$;

-- Archivar bloquea; demasiados intentos bloquean; borrar elimina todo
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
update nq_classes set archived_at = now();
set role anon;
do $$ begin
  assert nq_student_sync((select v from t_state where k='tok'),'{}')->>'error'='archived';
  perform nq_student_join('CCCCCC','DDDDD') from generate_series(1,15);
  assert nq_student_join('CCCCCC','DDDDD')->>'error'='locked';
end $$;
reset role;
delete from nq_classes;
do $$ begin assert (select count(*) from nq_students)+(select count(*) from nq_progress)+(select count(*) from nq_devices)=0, 'borrado en cascada'; end $$;
select 'NovaQuest DB: todas las pruebas superadas' as resultado;
