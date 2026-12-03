'use strict';
// NovaQuest · Fase 2: comprobaciones estáticas de seguridad y privacidad
const test=require('node:test');const assert=require('node:assert');const fs=require('node:fs');
const sql=fs.readFileSync('supabase/novaquest-fase2.sql','utf8');
const game=fs.readFileSync('novaquest/index.html','utf8');
const panel=fs.readFileSync('novaquest/docente.html','utf8');
const tables=['nq_teachers','nq_classes','nq_students','nq_devices','nq_progress','nq_join_failures'];
test('todas las tablas NovaQuest tienen RLS',()=>{for(const t of tables)assert.match(sql,new RegExp('alter table public\\.'+t+'\\s+enable row level security'),t)});
test('las funciones SECURITY DEFINER fijan search_path',()=>{const defs=[...sql.matchAll(/create or replace function[\s\S]*?\$\$/g)].map(m=>m[0]).filter(f=>/security definer/.test(f));assert.ok(defs.length>=5);for(const f of defs)assert.match(f,/set search_path/,f.slice(0,80))});
test('el alumnado sin cuenta solo puede ejecutar 4 funciones',()=>{const g=[...sql.matchAll(/grant execute on function([\s\S]*?)to anon/g)].map(m=>m[1]).join(' ');for(const f of ['nq_student_join','nq_student_pull','nq_student_sync','nq_student_leave'])assert.ok(g.includes(f),f);assert.doesNotMatch(g,/nq_purge_inactive|nq_device_student/)});
test('el progreso guardado usa una lista cerrada de campos',()=>{assert.match(sql,/where key in \('v','stats','mathBest','mathLvl','code','ach','parts','flags','coins','age','lang','reviewDue','lastActivity'\)/)});
test('el token del dispositivo se guarda solo como hash',()=>{assert.match(sql,/token_hash text primary key/);assert.match(sql,/digest\(v_token, 'sha256'\)/)});
test('el juego y el panel no contienen claves secretas',()=>{for(const [n,src] of [['juego',game],['panel',panel]]){assert.doesNotMatch(src,/service_role|sb_secret_|eyJhbGciOi/,n)}});
test('el juego envía solo el progreso, nunca el nombre del perfil',()=>{const m=game.match(/function cloudPayload\(\)\{[\s\S]*?\n/);assert.ok(m);assert.doesNotMatch(m[0],/S\.name|alias/)});
test('el panel escapa los textos de la base de datos',()=>{assert.match(panel,/const esc=/);assert.match(panel,/\$\{esc\(s\.alias\)\}/);assert.match(panel,/\$\{esc\(cur\.name\)\}/)});
test('existe la información de privacidad enlazada desde el panel',()=>{assert.ok(fs.existsSync('novaquest/privacidad.html'));assert.match(panel,/privacidad\.html/)});
