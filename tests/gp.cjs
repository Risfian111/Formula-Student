// Test actual bundled player with a GL call recorder and in-memory CSV fixtures.
const fs=require('node:fs'),vm=require('node:vm'),path=require('node:path'),assert=require('node:assert/strict');
const player=fs.readFileSync(path.join(__dirname,'../race/GrandPrix.html'),'utf8').split('<script>')[1].split('</script>')[0];
const glState={},calls=[],buffers=[],shaders=[];
let vao;
let gl=new Proxy({VERTEX_SHADER:1,FRAGMENT_SHADER:2,ARRAY_BUFFER:3,ELEMENT_ARRAY_BUFFER:4,
 getUniformLocation:(p,u)=>u,createVertexArray:()=>({}),getShaderParameter:()=>true,getProgramParameter:()=>true,
 shaderSource:(s,t)=>shaders.push(t),bindVertexArray:a=>vao=a,
 bufferData:(type,data)=>{vao[type]=buffers.length;buffers.push(data)},
 uniformMatrix3fv:(loc,flag,v)=>glState[loc]=v,uniform3fv:(loc,v)=>glState[loc]=v,uniform1i:(loc,v)=>glState[loc]=v,
 uniform2f:(loc,...v)=>glState[loc]=v,uniform3f:(loc,...v)=>glState[loc]=v,
 drawElements:()=>calls.push({...glState,vao})
},{get:(t,k)=>t[k]||(()=>{})});
let ctx=new Proxy({},{get:(t,k)=>t[k]||(()=>{})});
const controls={};
const el=()=>({clientWidth:1152,clientHeight:648,selectedIndex:0,value:1,options:Array.from({length:6},(_,i)=>({text:'camera'+i})),getContext:key=>key==='webgl2'?gl:ctx});
const get=k=>controls[k]??=el();
const context=vm.createContext({atob,devicePixelRatio:1,performance:{now:()=>0},window:{},document:{getElementById:get,createElement:el},requestAnimationFrame:()=>{}});
function read(v){return vm.runInContext(v,context,{displayErrors:false})}
try{
 read(player);assert.equal(get('src').textContent,'Demo · model numerik');
 assert(read('lap.rows.length')>5000);assert(read('lap.t1')>205);
 assert.equal(shaders.length,2);
 const out=process.argv[2];
 if(out){
   fs.mkdirSync(out,{recursive:true});fs.writeFileSync(path.join(out,'shaders.json'),JSON.stringify(shaders))
   buffers.forEach((a,i)=>fs.writeFileSync(path.join(out,String(i)),Buffer.from(a.buffer)));
 }
 for(let i=0;i<6;i++){
  calls.length=0;get('cam').selectedIndex=i;
  read('pos='+[1.05,3,16,69,103,115][i]);get('cam').onchange();
  assert(calls.length>100);
  for(let c of calls){
    assert(c.model.every(Number.isFinite)&&c.camera.every(Number.isFinite));
    assert(c.paint.every(Number.isFinite));assert(c.center.every(Number.isFinite));
  }
  if(out)fs.writeFileSync(path.join(out,'calls'+i+'.json'),JSON.stringify(calls));
 }
 if(process.argv[3]==='clip' && out){
  const frames=[];
  for(let j=0;j<500;j++){
   const time=.002+j/25,cam=time<3.6?0:time<6.8?1:time<9.8?2:time<13.24?3:time<14.64?4:5;
   calls.length=0;get('cam').selectedIndex=cam;read('pos='+time);get('cam').onchange();
   fs.writeFileSync(path.join(out,'shot'+j+'.json'),JSON.stringify(calls));
   const a=read("sample(lap,pos)");
   frames.push({t:time,cam,speed:a[18],soc:a[19],m:a[20],power:a[21],d:a[24]});
  }
  fs.writeFileSync(path.join(out,'frames.json'),JSON.stringify(frames))
 }
 let col='time_s x_m y_m z_m roll_rad pitch_rad yaw_rad n_FL_raw n_FR_raw n_RL_raw n_RR_raw soc pack_V pack_A motor_Nm'.split(' ');
 function csv(ext,raw=79.9971){
  const keys=ext?[...col,'soc_pct','throttle','brake','speed_kmh',...['aToe','aCamber'].flatMap(t=>['FL','FR','RL','RR'].map(k=>t+'_'+k+'_deg'))]:col;
  return [keys.join(','),...[0,4].map(t=>keys.map(k=>({time_s:t,x_m:t*2,soc:ext?raw/100:raw,soc_pct:raw,pack_V:290,pack_A:7,motor_Nm:86,aToe_FL_deg:-5,aToe_FR_deg:4,speed_kmh:7.2,n_FL_raw:10}[k]||0)).join(','))].join('\n')
 }
 for(let ext of [true,false]){
  context.txt=csv(ext);read("loadLap(parseCSV(txt,'SMOKE.csv'));pos=4;render()");
  assert.equal(get('soc').textContent,'79,997');assert.equal(get('speed').textContent,'7');
  assert.equal(get('angles').textContent,ext?'5,0 / 4,0':'—');assert.equal(read("sample(lap,4)[6]"),40);
 }
 context.txt=csv(true,110);assert.throws(()=>read("parseCSV(txt,'RACE.csv')"));
 assert.throws(()=>read("parseCSV('bad','demo.csv')"));
 get('demo').onclick();get('play').onclick();read('loop(100)');assert(read('pos>.04'));get('play').onclick();
 assert(!read('run'));get('seek').value=145;get('seek').oninput();assert.equal(read('pos'),145);
 console.log('PASS GP player | six camera transforms, 3D draw calls, CSV v1 and v2, time controls, invalid input. DOM and GL calls simulated.');
}catch(err){console.error(String(err),String(err.stack).slice(-640));process.exitCode=1}
