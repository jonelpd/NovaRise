// Planeta Nova · Planeta Enigma: comprobaciones estáticas de los retos de lógica
const test=require('node:test'),assert=require('node:assert');
const fs=require('fs'),path=require('path');
const src=fs.readFileSync(path.join(__dirname,'..','novaquest','index.html'),'utf8');
test('la isla del Planeta Enigma existe y está enlazada en el mapa',()=>{
  assert.ok(fs.existsSync(path.join(__dirname,'..','novaquest','mapa','isla-enigma.webp')));
  assert.match(src,/data-go="logicmenu"/);assert.match(src,/id="s-logicmenu"/);
});
test('los ocho retos y la Esfinge están definidos',()=>{
  for(const id of ['lfig','lodd','lbal','lbal2','lsud','lwho','lsym','lhan','jefe_lesf'])assert.ok(src.includes(`{id:'${id}'`),id);
});
test('cada texto de lógica existe en español y en inglés',()=>{
  const used=new Set([...src.matchAll(/tr\('((?:lq|le|sud|lw|ls|han)_[a-z0-9_]+|pe_t|pe_d|lm_p|pt_log|qx_4s)'/g)].map(m=>m[1]));
  const es=src.slice(src.indexOf("qx_3h:'3 torres"),src.indexOf("pet_t:'Mis mascotas'"));
  const en=src.slice(src.indexOf("qx_3h:'3 towers"),src.indexOf("pet_t:'My pets'"));
  assert.ok(used.size>=15);
  for(const k of used){assert.ok(es.includes(k+':'),'es '+k);assert.ok(en.includes(k+':'),'en '+k)}
});
test('el sudoku generado tiene solución única',()=>{
  const m=src.match(/function sudSolve\(g,n,bw,bh,lim=2\)\{[\s\S]*?return cnt\}/);assert.ok(m);
  const sudSolve=new Function(m[0]+';return sudSolve')();
  const sol=[1,2,3,4,3,4,1,2,2,1,4,3,4,3,2,1];
  assert.equal(sudSolve(sol.slice(),4,2,2),1);
  const g=sol.slice();g[0]=g[5]=g[10]=g[15]=0;assert.equal(sudSolve(g,4,2,2),1);
  assert.equal(sudSolve(new Array(16).fill(0),4,2,2),2);
});
test('el Búho, los logros de lógica y el panel docente conocen el Planeta Enigma',()=>{
  assert.match(src,/\{id:'buho',from:'lesf'/);
  assert.match(src,/\{id:'esfinge',/);assert.match(src,/\{id:'logico',/);
  const doc=fs.readFileSync(path.join(__dirname,'..','novaquest','docente.html'),'utf8');
  assert.match(doc,/Razonamiento lógico/);
  for(const id of ['lfig','lodd','lbal','lbal2','lsud','lwho','lsym','lhan'])assert.ok(doc.includes(`"id":"${id}"`),id);
});
