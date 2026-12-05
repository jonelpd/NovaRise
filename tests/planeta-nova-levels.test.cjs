// Planeta Nova · comprueba que los 30 niveles de programación tienen solución
// con el número de bloques que se pide para conseguir 3 estrellas.
const test=require('node:test'),assert=require('node:assert'),fs=require('node:fs'),path=require('node:path');
const src=fs.readFileSync(path.join(__dirname,'..','novaquest','index.html'),'utf8');
const LV=new Function(src.slice(src.indexOf('const ALL='),src.indexOf('[5,11,17,23'))+';return LV')();
const DX=[0,1,0,-1],DY=[-1,0,1,0];
const B=a=>a.map(x=>typeof x==='string'?{t:x}:x[0]==='rep'?{t:'rep',n:x[1],body:B(x[2])}:x[0]==='if'?{t:'if',c:x[1],body:B(x[2])}:{t:x[0],body:B(x[1]||[])});
const cnt=l=>l.reduce((s,b)=>s+1+(b.body?cnt(b.body):0),0);
const types=l=>l.flatMap(b=>[b.t,...(b.body?types(b.body):[])]);
function sim(l,prog,fn=[]){const g=l.map.map(r=>r.split(''));let x,y,d=l.d,gems=0,got=0;
 g.forEach((r,yy)=>r.forEach((c,xx)=>{if(c==='R'){x=xx;y=yy;r[xx]='.'}if(c==='G')gems++}));
 const hasS=l.map.join('').includes('S'),ahead=()=>{const r=g[y+DY[d]];return r?r[x+DX[d]]:undefined};
 const sense=c=>{const a=ahead(),free=a!==undefined&&a!=='#';return c==='free'?free:!free};
 function* walk(L,dep=0){if(dep>14)throw 'deep';for(const b of L){if(b.t==='rep'){for(let i=0;i<b.n;i++)yield* walk(b.body,dep+1)}
  else if(b.t==='until'){for(let i=0;i<80;i++){yield{t:'tick'};yield* walk(b.body,dep+1)}}
  else if(b.t==='if'){yield{t:'tick'};if(sense(b.c))yield* walk(b.body,dep+1)}
  else if(b.t==='call'){yield{t:'tick'};yield* walk(fn,dep+1)}else yield b}}
 let steps=0;for(const b of walk(prog)){if(++steps>600)return 'long';if(b.t==='tick')continue;
  if(b.t==='L')d=(d+3)%4;else if(b.t==='R')d=(d+1)%4;else{const c=ahead();if(c===undefined)return 'edge';if(c==='#')return 'wall';
   x+=DX[d];y+=DY[d];if(g[y][x]==='G'){g[y][x]='.';got++}if(g[y][x]==='P')g[y][x]='O'}
  if(got===gems&&(!hasS||g[y][x]==='S'))return 'win'}return 'end'}
const AUTO=[['until',[['if','free',['F']],['if','block',['R']]]]];
const SPIRAL=[['rep',3,[['rep',4,['F']],'R']],['rep',2,['F']],'R',['rep',2,['F']]];
const RIVER=[['rep',4,['F']],'R',['rep',2,['F']],'R',['rep',4,['F']]];
const SOL=[[['F','F','F','F']],[['F','F','R','F','F']],[['F','F','R','F','F']],[['F','R','F','L','F','R','F']],
 [[['rep',6,['F']]]],[['F',['rep',3,['R','F','L','F']]]],[[['rep',3,[['rep',4,['F']],'R']]]],
 [['F','R','F','F','L','F','F','L','F','F']],[RIVER],[SPIRAL],[[['rep',6,['F']]]],[RIVER],
 [[['rep',4,[['rep',4,['F']],'R']]]],[[['rep',8,['F']]]],
 [[['rep',3,['F']],'R',['rep',2,['F']],'R',['rep',3,['F']],'L',['rep',2,['F']],'L',['rep',3,['F']]]],
 [['F',['rep',4,['R','F','L','F']]]],[[['rep',2,[['rep',4,['F']],'R']]]],[SPIRAL],[AUTO],[AUTO],
 [[['call'],'F',['call'],'F'],['L','F','R','F','F','R','F','L']],[['F',['rep',3,['R','F','L','F']]]],[RIVER],[AUTO],
 [[['rep',2,[['rep',3,['F']],'L',['rep',3,['F']],'R']]]],
 [[['rep',2,[['rep',4,['F']],'R','F','R',['rep',4,['F']],'L','F','L']]]],
 [[['rep',2,[['rep',4,['F']],'L',['rep',4,['F']],'R']]]],
 [[['rep',3,[['rep',5,['F']],'R','F','R',['rep',5,['F']],'L','F','L']]]],
 [[['rep',2,[['rep',5,['F']],'R','F','R',['rep',5,['F']],'L','F','L']]]],
 [[['rep',3,[['rep',3,['F']],'R',['rep',3,['F']],'L']]]]];
test('hay una solución de referencia por nivel',()=>assert.strictEqual(SOL.length,LV.length));
LV.forEach((l,i)=>test(`nivel ${i+1} (${l.n.es}) se resuelve con ${l.opt} bloques o menos`,()=>{
 const [p,f=[]]=SOL[i],P=B(p),F=B(f);
 assert.strictEqual(sim(l,P,F),'win');
 assert.ok(cnt(P)+cnt(F)<=l.opt,`usa ${cnt(P)+cnt(F)} bloques`);
 for(const t of types([...P,...F]))assert.ok(l.b.includes(t),`bloque ${t} no disponible`);
 if(l.start)assert.notStrictEqual(sim(l,B(l.start)),'win','el programa con bug no debería ganar');
}));
