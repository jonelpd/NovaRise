-- Planeta Nova · Fase 3: pruebas de tareas, duelos de clase e informe semanal (se ejecutan tras novaquest-db.test.sql)
\set ON_ERROR_STOP 1
create table if not exists public.t3(k text primary key, v text); grant all on public.t3 to anon, authenticated; truncate public.t3;

-- Preparación: el docente A crea una clase con una alumna y ella se une desde el juego
set role authenticated; set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
insert into nq_classes(name) values ('4B');
insert into nq_students(class_id,alias) select id,'Marta' from nq_classes;
reset role; delete from t_state where k='tok';
insert into t_state select 'tok', nq_student_join((select code from nq_classes),(select student_code from nq_students))->>'token';
set role anon;
do $$ begin perform nq_student_sync((select v from t_state where k='tok'),'{"v":1,"stats":{"ok":6,"total":8}}'); end $$;
reset role;

-- El docente A crea tareas y un duelo
set role authenticated; set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
insert into nq_assignments(class_id,kind,target,goal,due_on) select id,'math','frac',2,current_date+3 from nq_classes;
insert into nq_assignments(class_id,kind,target,due_on) select id,'code','5',current_date+5 from nq_classes;
insert into nq_duels(class_id,foe,target_hits,ends_at,hits,ended_at) select id,'num',3,now()+interval '10 minutes',999,now() from nq_classes;
do $$ begin
  assert (select count(*) from nq_assignments)=2, 'el docente crea tareas';
  assert (select hits from nq_duels)=0 and (select ended_at from nq_duels) is null, 'el docente no fija golpes ni fin';
  begin insert into nq_assignments(class_id,kind,target,due_on) select id,'math','<script>',current_date from nq_classes;
    raise exception 'objetivo no válido aceptado'; exception when check_violation then null; end;
  begin insert into nq_duels(class_id,foe,target_hits) select id,'num',10 from nq_classes;
    raise exception 'no debe haber dos duelos activos'; exception when unique_violation then null; end;
end $$;
insert into t3 select 'duel', id::text from nq_duels;

-- Docente B no ve tareas ni duelos de A, ni puede crearlos en su clase
set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
do $$ begin
  assert (select count(*) from nq_assignments)=0 and (select count(*) from nq_duels)=0, 'B no ve lo de A';
  begin insert into nq_assignments(class_id,kind,target,due_on) values ((select v::uuid from t3 limit 0),'math','suma',current_date);
    exception when others then null; end;
end $$;
reset role;
do $$ begin assert (select count(*) from nq_assignments)=2, 'B no crea tareas ajenas'; end $$;

-- Alumnado: ve sus tareas y el duelo, y golpea (con límite de ritmo)
set role anon;
do $$ declare tok text := (select v from t_state where k='tok'); r jsonb; d uuid := (select v::uuid from t3 where k='duel'); begin
  begin perform 1 from nq_assignments; raise exception 'anon no debe leer tareas'; exception when insufficient_privilege then null; end;
  begin perform 1 from nq_duel_hits; raise exception 'anon no debe leer golpes'; exception when insufficient_privilege then null; end;
  r := nq_student_tasks(tok);
  assert (r->>'ok')::boolean and jsonb_array_length(r->'tasks')=2, 'el alumno ve 2 tareas';
  assert r->'duel'->>'foe'='num' and (r->'duel'->>'target_hits')::int=3, 'el alumno ve el duelo activo';
  assert nq_student_tasks(repeat('b',64))->>'error'='unknown_device';
  assert (nq_duel_hit(tok,d)->>'hits')::int=1, 'primer golpe';
  assert nq_duel_hit(tok,d)->>'error'='too_fast', 'límite de un golpe cada 2 segundos';
  assert nq_duel_hit(repeat('c',64),d)->>'error'='unknown_device';
end $$;
reset role;
-- simula que pasa el tiempo y completa el duelo
update nq_duel_hits set last_hit_at = now() - interval '5 seconds';
set role anon;
do $$ declare tok text := (select v from t_state where k='tok'); d uuid := (select v::uuid from t3 where k='duel'); r jsonb; begin
  r := nq_duel_hit(tok,d); assert (r->>'hits')::int=2 and not (r->>'done')::boolean;
end $$;
reset role; update nq_duel_hits set last_hit_at = now() - interval '5 seconds'; set role anon;
do $$ declare tok text := (select v from t_state where k='tok'); d uuid := (select v::uuid from t3 where k='duel'); r jsonb; begin
  r := nq_duel_hit(tok,d); assert (r->>'done')::boolean, 'el duelo termina al llegar al objetivo';
  assert nq_duel_hit(tok,d)->>'error'='over', 'no se golpea un duelo terminado';
  assert nq_student_tasks(tok)->'duel' = 'null'::jsonb, 'el duelo terminado ya no aparece';
end $$;
reset role;
do $$ begin assert (select hits from nq_duel_hits)=3 and (select hits from nq_duels)=3, 'golpes contados'; end $$;

-- Informe semanal: al cambiar de semana se guarda la copia base
update nq_progress set week_key = '2000-01';
set role anon;
do $$ declare tok text := (select v from t_state where k='tok'); begin
  perform nq_student_sync(tok,'{"v":1,"stats":{"ok":20,"total":25}}');
end $$;
reset role;
do $$ begin
  assert (select week_key from nq_progress) = to_char(now(),'IYYY-IW'), 'semana actual';
  assert (select week_base->'stats'->>'total' from nq_progress) = '8', 'la base guarda el progreso de antes';
  assert (select data->'stats'->>'total' from nq_progress) = '25';
end $$;
select 'Planeta Nova fase 3: todas las pruebas superadas';
