// Exercise bundled player code. Optional draw-call capture for the offscreen OpenGL ES renderer.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const ROOT=path.join(__dirname,'..'),dir=process.argv[2],clip=process.argv[3]==='movie',op=!!dir;
const {createCanvas}=op?require('@napi-rs/canvas'):{};
const src=fs.readFileSync(path.join(ROOT,'race/Grid08.html'),'utf8').split('<script>')[1].split('</script>')[0];
const vao=[],data=[],prog=[],calls=[],dims=[1536,864],controls={};
let current,stage,atlas;
const dummy=new Proxy({measureText:t=>({width:t.length*52})},{get:(o,k)=>o[k]||(()=>{})});
const gl=new Proxy({ARRAY_BUFFER:1,ELEMENT_ARRAY_BUFFER:2,COMPILE_STATUS:4,LINK_STATUS:5,
 createProgram:()=>{let q={code:[],index:prog.length,u:{}};prog.push(q);return q},
 createShader:()=>({}),shaderSource:(s,c)=>s.src=c,attachShader:(p,k)=>p.code.push(k.src),
 getShaderParameter:()=>true,getProgramParameter:()=>true,getUniformLocation:(p,k)=>k,
 createVertexArray:()=>{let o={index:vao.length};vao.push(o);return o},bindVertexArray:o=>current=o,
 bufferData:(mode,a)=>{current[mode]=data.length;data.push(Buffer.from(a.buffer,a.byteOffset,a.byteLength))},
 useProgram:p=>stage=p,uniformMatrix3fv:(k,b,v)=>stage.u[k]=v,uniform3fv:(k,v)=>stage.u[k]=v,uniform4fv:(k,v)=>stage.u[k]=v,
 uniform1i:(k,v)=>stage.u[k]=v,uniform1f:(k,v)=>stage.u[k]=v,uniform2f:(k,a,b)=>stage.u[k]=[a,b],
 texImage2D:(...args)=>atlas=args.at(-1),drawElements:()=>{calls.push([current.index,stage.u.model,stage.u.center,stage.u.base,stage.u.accent,stage.u.trim])}
},{get:(obj,k)=>k in obj?obj[k]:(()=>{})});
function element(){let fields={};return {hidden:false,style:dummy,dataset:{},selectedIndex:0,options:[{}],value:1,classList:dummy,lastChild:{},querySelector:s=>fields[s]??={append:()=>{}},append:()=>{},getContext:k=>k==='webgl2'?gl:dummy}}
const el=id=>controls[id]??=element();
if(op){controls.hud=createCanvas(...dims);controls.map=createCanvas(304,350)}
el('gl').clientWidth=dims[0];el('gl').clientHeight=dims[1];
const env=vm.createContext({document:{getElementById:el,body:element(),createElement:k=>op&&k==='canvas'?createCanvas(1,1):element()},window:{devicePixelRatio:1,addEventListener:()=>{}},TextDecoder,Blob,Response,DecompressionStream,atob,console:{error:e=>{throw Error(e.message)}},performance,requestAnimationFrame:()=>{}});
function exe(x){return vm.runInContext(x,env,{displayErrors:false})}
function save(n,q){fs.writeFileSync(path.join(dir,n),Buffer.isBuffer(q)?q:JSON.stringify(q))}
function hud(){
 const canvas=controls.hud,c=canvas.getContext('2d');
 c.save();c.textAlign='left';
 function rect(x,y,w,h,col){c.fillStyle=col;c.fillRect(x,y,w,h)}
 function txt(x,y,word,size,color='white',bold=700){c.font=bold+' '+size+'px DejaVu Sans';c.fillStyle=color;c.fillText(word,x,y)}
 const dark='#070f1df1',aqua='#69fbd7',light='#b5c8e1';
 rect(0,0,1536,56,dark);rect(0,0,11,56,'#fc2146');txt(36,36,'FORMULA',26);txt(184,36,'LAB',26,'#ff3b53');
 txt(300,35,'GRID 08    /    HOCKENHEIM F',18,light);txt(1085,35,'SIMULASI NUMERIK     •     FS01 EV',16,aqua);
 rect(0,780,1536,84,dark);rect(0,777,1536,3,'#fc2146');
 const a=exe('sample(focus,now)'),pilot=exe('info.drivers[focus]');
 const btns=exe('buttons'),sorted=Array.from(btns).map(b=>+b.dataset.car);
 const D=exe('info.drivers');
 rect(26,80,168,305,dark);txt(42,104,'LAP  1 / 1',15,light);rect(26,117,168,2,'#ff2945');
 sorted.forEach((k,i)=>{let y=143+32*i;let q=D[k];let sel=(q.no===pilot.no);
 if(sel)rect(26,y-23,168,32,'#164642');txt(39,y,i+1+'',15,sel?aqua:light);rect(61,y-14,5,17,'#'+q.trim);txt(78,y,q.no+'  '+q.name,15,sel?aqua:'white')});
 rect(1315,80,192,52,dark);txt(1359,114,el('t0').textContent,22);
 rect(1325,551,177,204,dark);c.drawImage(controls.map,1329,555,169,196);
 let st=el('notice').textContent;
 if(st){let width=st.length*11+42;rect(768-width/2,78,width,49,dark);c.textAlign='center';txt(768,110,st,18,aqua);c.textAlign='left'}
 let positions=[34,279,563,769,953,1152,1352];
 let words=[['#'+pilot.no+'   '+pilot.name,pilot.style],['KAMERA',['Grid TV','Chase','Front ¾','Cockpit','Trackside','Helikopter','Orbit','Atas','Rombongan'][el('cam').selectedIndex]],['KECEPATAN',el('v').textContent+' km/jam'],['GAS   /   REM',el('th').textContent+' / '+el('br').textContent+' %'],['TORSI',el('trq').textContent+' Nm'],['DAYA DC',el('pow').textContent+' kW'],['SOC',el('soc').textContent+' %']];
 for(let j=0;j<7;j++){let x=positions[j];txt(x,807,words[j][0],15,light);txt(x,841,words[j][1],23,j===0||j===2?aqua:'white')}
 c.restore();return canvas.toBuffer('image/png')
}
async function main(){
 await exe(src);
 assert(exe('ready && !!draw3D'));assert.equal(exe('N'),8);
 assert.equal(exe('info.plans'),exe('plans.length'));assert.equal(exe('csv'),fs.readFileSync(path.join(ROOT,'race/grid/grid.csv'),'utf8'));
 console.log('PASS embedded grid and runner, eight profiles, times and planner log.');
 el('play').onclick();assert(exe('playing'));el('play').onclick();assert(!exe('playing'));
 el('lines').onclick();assert(exe('line && now>3 && focus===ai'));el('move').onclick();assert(exe('playing && line && focus===ai'));
 el('pass').onclick();assert(exe('playing && now>0'));el('start').onclick();assert(exe('!playing && now===-3'));
 for(let i=0;i<8;i++){
   exe('now=-3;render();buttons['+i+'].onclick()');assert.equal(exe('focus'),i);
   el('seek').value=11+3*i;el('seek').oninput();assert.equal(exe('now'),11+3*i);
   el('cam').selectedIndex=i;calls.length=0;el('cam').onchange();
   assert(calls.length>14);
   for(const c of calls){assert(c[1].every(Number.isFinite)&&c[2].every(Number.isFinite))}
   assert(prog[0].u.camera.every(Number.isFinite));
 }
 el('cam').selectedIndex=8;el('cam').onchange();assert(prog[0].u.camera.every(Number.isFinite));
 exe('now=info.duration_s;render()');assert(el('notice').textContent.includes('FINIS'));
 console.log('PASS play/pause, A* overlay, overtakes, seek, all cameras and drivers, finish. DOM/GL call recorder, no browser.');
 if(!op)return;
 fs.mkdirSync(dir,{recursive:true});save('meta.json',{vao,dims,programs:prog.map(q=>q.code)});
 save('signs.rgba',atlas.data());data.forEach((b,i)=>save('b'+i,b));
 const shots=[[8,-1.5],[1,5.1],[2,3.5],[5,4.52],[3,15.67],[4,101.82],[6,5.8],[7,14],[0,9.9],[8,1.75]];
 for(let j=0;j<(clip?550:shots.length);j++){
   const t=clip?-2+j/25:shots[j][1];
   const cam=clip?(t<1.5?8:t<3.75?2:t<6.72?1:t<9.45?5:t<12.4?0:t<14.95?3:t<17.7?6:2):shots[j][0];
   calls.length=0;el('cam').selectedIndex=cam;
   exe('focus=ai;now='+t+';labels=true;line='+(cam===5||cam===1)+';render()');
   const a=prog[0].u;
   save('f'+j+'.json',{uniforms:{camera:a.camera,zoom:a.zoom,eye:a.eye,number:a.number,poses:a['poses[0]'],lightCount:a.lightCount},calls});
   save('h'+j+'.png',hud())
 }
}
main().catch(e=>{console.error(String(e.stack).slice(-850));process.exitCode=1})
