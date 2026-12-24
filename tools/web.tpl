<!doctype html>
<html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>FS01 · Grand Prix</title>
<style>
*{box-sizing:border-box}
:root{font:14px system-ui,Arial,sans-serif;color:#f6f8fe;background:#0a0e17;--mut:#b3bccb;--gold:#ffca41;--red:#ff3356;--line:#313846;--aqua:#4ee7bd;font-variant-numeric:tabular-nums}
body{margin:0}main{max-width:1950px;margin:auto}header,.row,.buttons,.timeline,.info{display:flex;align-items:center;gap:14px;flex-wrap:wrap}
header{justify-content:space-between;padding:17px 3.2%;background:#101622;border-bottom:1px solid #2b3442}
h1{display:flex;align-items:center;gap:11px;letter-spacing:-1px;font-size:24px;font-style:italic;margin:0;font-weight:900}
h1 i{display:block;transform:skewX(-28deg);background:#ff3356;width:21px;height:19px;box-shadow:-5px 0 #101622,-10px 0 var(--red);margin-left:10px}
h1 small{font-style:normal;font-size:12px;color:var(--mut);border-left:1px solid #475163;padding-left:12px;letter-spacing:2px}
button,select,.upload{font:inherit;font-size:13px;font-weight:630;border-radius:5px;background:#1d2533;border:1px solid #3a4556;color:white;padding:9px 13px;cursor:pointer}
button:hover,.upload:hover,select:hover{border-color:var(--gold)}.upload{background:#f5f7fb;color:#0e1523}
:focus-visible,.upload:focus-within{outline:3px solid var(--gold)}
#pick{position:absolute;width:1px;height:1px;opacity:0}
.stage{height:clamp(420px,68vh,940px);position:relative;overflow:hidden;background:#a9c8df;border-bottom:1px solid var(--line)}
canvas{display:block}#scene,#fallback{position:absolute;inset:0;width:100%;height:100%;touch-action:pan-y}
[hidden]{display:none!important}
.stage:after{content:"";position:absolute;inset:0;pointer-events:none;background:linear-gradient(180deg,#0a0f1e42,transparent 25%,transparent 68%,#060e1c70)}
.live,.speed,.map,.cam{position:absolute;z-index:1}
.live{top:20px;left:3%;background:#0b1321eb;border-left:4px solid var(--red);padding:11px 17px;border-radius:3px;max-width:58%}
.live b,small,.map span,.cam{font-weight:700;letter-spacing:1.25px;text-transform:uppercase;font-size:11px}
.live b{color:var(--gold)}.live strong{display:block;font-size:16px;margin-top:2px}
.cam{right:3%;top:20px;padding:9px 11px;background:#101622db;border-radius:3px}
.speed{bottom:21px;left:3%;text-shadow:0 2px 9px #182130;font-weight:760;line-height:1}
#speed{font-size:clamp(50px,7.2vw,98px);font-style:italic;letter-spacing:-4px;margin-right:12px}
#dist{color:white;display:block;margin-top:8px;letter-spacing:.8px}
.map{background:#0a111fe8;right:3%;bottom:21px;width:155px;border-radius:6px;padding:12px;box-shadow:0 6px 20px #0002}
#route{width:100%;height:129px}.map span{display:block;text-align:center;color:#d4dfed}
.bar{padding:16px 3.2%;background:#101622;border-bottom:1px solid var(--line)}
.timeline{flex-wrap:nowrap}#play{background:var(--gold);color:#101624;border-color:transparent;min-width:78px}
input[type=range]{accent-color:var(--red);flex:1;min-width:30px;cursor:pointer;height:19px}
#time{font-weight:680;font-size:14px}
.stats{display:grid;grid-template-columns:repeat(6,1fr);padding:20px 3.2% 14px;gap:18px}
.stats>div{border-left:2px solid #303746;padding-left:15px}.stats small{display:block;color:var(--mut);margin-bottom:5px}
.stats b{font-size:clamp(18px,2vw,32px);letter-spacing:-.6px}.stats .unit{font-size:13px;color:#cbd4e2;margin-left:5px}
meter{height:7px;width:100%;display:block;border:0;margin:4px 0;background:#293140}meter::-webkit-meter-bar{background:#293140;border:0}meter::-webkit-meter-optimum-value{background:var(--aqua)}#br::-webkit-meter-optimum-value{background:var(--red)}
.info{justify-content:space-between;padding:4px 3.2% 20px;color:#a7b2c5;font-size:12px}
#message:not(:empty){padding:10px 3%;background:#502032;color:white}body.full .stage{height:calc(100vh - 144px)}
@media(max-width:800px){.stats{grid-template-columns:repeat(3,1fr)}.buttons{gap:7px}header{gap:12px}.stage{height:52vh;min-height:310px}.cam{top:12px;font-size:9px}.live{top:12px;padding:7px 11px}.map{width:96px;bottom:12px;padding:7px}#route{height:82px}.map span{font-size:8px}.live b{font-size:9px}.live strong{font-size:13px}.speed{bottom:13px}.buttons>*{font-size:12px;padding:8px}.timeline{gap:8px}.timeline select{max-width:72px}#time{font-size:12px}#play{min-width:57px;padding:8px}#total{display:none}.info{font-size:11px}.stats>div{padding-left:8px}.stats .unit{font-size:11px}.stats{gap:13px}.stats small{font-size:10px}}
@media(max-width:460px){.cam{display:none}.live{max-width:87%}.buttons{width:100%}#cam{max-width:124px}.stage{height:43vh}#expand{display:none}}
</style></head><body><main>
<header><h1><i></i>FS01 <small>Grand Prix</small></h1><div class="buttons">
<select id="cam" aria-label="Kamera"><option>Front ¾</option><option>Chase</option><option>Cockpit</option><option>Top</option><option>Trackside</option><option>Orbit</option></select>
<button id="expand">Perbesar</button><button id="demo">Demo</button><label class="upload">Buka CSV <input id="pick" type="file" accept=".csv,text/csv"></label></div></header>
<div id="message" role="alert"></div>
<div class="stage"><canvas id="scene"></canvas><canvas hidden id="fallback"></canvas>
<div class="live"><b id="src"></b><strong id="event"></strong></div><span id="ct" class="cam"></span>
<div class="speed"><span id="speed"></span> km/jam <small id="dist"></small></div>
<div class="map"><canvas id="route" width="280" height="272"></canvas><span id="tracklabel"></span></div></div>
<div class="bar"><div class="timeline"><button id="play">Putar</button><output id="time"></output><input type="range" id="seek" aria-label="Waktu" min="0" step="0.001"><span id="total"></span>
<select id="rate" aria-label="Kecepatan putar"><option value=".25">0,25×</option><option value=".5">0,5×</option><option value="1" selected>1×</option><option value="2">2×</option><option value="4">4×</option></select></div></div>
<div class="stats">
<div><small>Torsi motor</small><b id="motor"></b><span class="unit">Nm</span></div>
<div><small>SOC</small><b id="soc"></b><span class="unit">%</span></div>
<div><small>Daya DC</small><b id="dc"></b><span class="unit">kW</span></div>
<div><small>Gas</small><b id="gas"></b><span class="unit">%</span><meter id="th" min="0" max="1"></meter></div>
<div><small>Rem</small><b id="brake"></b><span class="unit">%</span><meter id="br" min="0" max="1"></meter></div>
<div><small>Sudut FL / FR</small><b id="angles"></b><span class="unit">°</span></div>
</div><div class="info"><span id="sourceNote"></span><span>Spasi untuk putar atau jeda · C untuk ganti kamera · Berkas diproses lokal</span></div>
</main><script>
'use strict';
const $=id=>document.getElementById(id), R=Math.PI/180, COR=['FL','FR','RL','RR'];
const track=__TRACK_DATA__;
const demo=__SAMPLES__;
const meshes=__PACK__;
const add=(a,b)=>a.map((x,i)=>x+b[i]),mul=(a,k)=>a.map(x=>x*k),dif=(a,b)=>add(a,mul(b,-1)),dot=(a,b)=>a.reduce((t,x,i)=>t+x*b[i],0);
const unit=a=>mul(a,1/(Math.hypot(...a)||1)),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const C=Math.cos,S=Math.sin;
const ID=[1,0,0,0,1,0,0,0,1],rx=t=>[1,0,0,0,C(t),S(t),0,-S(t),C(t)],ry=t=>[C(t),0,-S(t),0,1,0,S(t),0,C(t)],rz=t=>[C(t),S(t),0,-S(t),C(t),0,0,0,1];
const mv=(m,v)=>[0,1,2].map(j=>m[j]*v[0]+m[j+3]*v[1]+m[j+6]*v[2]),mm=(m,n)=>[0,3,6].flatMap(i=>mv(m,n.slice(i,i+3)));
function parseCSV(text,name,example=false){
 const lines=text.trim().split(/\r?\n/),header=lines.shift().replace(/^\uFEFF/,'').split(',').map(k=>k.replace(/^"|"$/g,''));
 const index=Object.fromEntries(header.map((k,i)=>[k,i])),has=k=>k in index;
 const native=has('yaw_rad'),ext=has('aToe_FL_deg');
 if(!example&&!native)throw Error('Pilih CSV hasil START_FS, misalnya RACE.csv.');
 if(lines.length<2)throw Error('Butuh minimal dua sampel.');
 let dist=0,prev,rows=[],unwrap=0,spin=[0,0,0,0],lastYaw=0;
 for(let line of lines){
  let fields=line.split(',');
  const get=k=>{let v=fields[index[k]];if(!v?.trim()||!Number.isFinite(+v))throw Error('Data kosong atau invalid pada '+k);return +v};
  const t=get('time_s'),x=get('x_m'),y=get('y_m'),z=get('z_m'),body=['roll','pitch','yaw'].map(k=>native?get(k+'_rad'):get(k+'_deg')*R);
  const w=COR.map(k=>native?get('n_'+k+'_raw'):get(k+'_rpm')*(Math.PI/30));
  const toe=COR.map((k,i)=>native?(ext?get('aToe_'+k+'_deg')*(i%2?1:-1):0):i<2?get(k+'_deg'):0);
  const cam=COR.map((k,i)=>ext?get('aCamber_'+k+'_deg')*(i%2?1:-1):0);
  let speed=has('speed_kmh')?get('speed_kmh'):0;
  if(prev){
   let dt=t-prev.t;if(dt<=0)throw Error('Waktu harus meningkat.');
   const dx=Math.hypot(x-prev.x,y-prev.y);dist+=dx;
   if(!has('speed_kmh'))speed=3.6*dx/dt;
   spin=w.map((v,j)=>spin[j]+.5*dt*(v+prev.w[j]));
   const step=body[2]-lastYaw;unwrap-=2*Math.PI*Math.round(step/(2*Math.PI));
  }
  lastYaw=body[2];body[2]+=unwrap;
  const soc=has('soc_pct')?get('soc_pct'):get('soc')*(native?1:100);
  if(soc<0||soc>100.1 || (has('soc_pct')&&Math.abs(100*get('soc')-soc)>.0001))throw Error('Satuan SOC tidak sesuai.');
  const a=[x,y,z,...body,...spin,...toe,...cam,speed,soc,get('motor_Nm'),get('pack_V')*get('pack_A')/1000,has('throttle')?get('throttle'):0,has('brake')?get('brake'):0,dist];
  rows.push({t,a});prev={t,x,y,w};
 }
 const id=name.replace(/\.csv$/i,'').toUpperCase(),gp=['RACE','HOCKENHEIM','SMOKE','GRANDPRIX'].includes(id);
 return {rows,id,gp,example,ext,legacy:native&&!ext,t0:rows[0].t,t1:rows[rows.length-1].t,z0:rows[0].a[2]};
}
function sample(lap,t){
 let a=lap.rows,i=0,j=a.length-1;
 while(j-i>1){let k=(i+j)>>1;if(a[k].t<t)i=k;else j=k}
 let r=Math.max(0,Math.min(1,(t-a[i].t)/(a[j].t-a[i].t)));
 return a[i].a.map((v,k)=>v+r*(a[j].a[k]-v));
}
const vertex=`#version 300 es
precision highp float;
in vec3 position;
uniform mat3 model,camera;
uniform vec3 center,eye;
uniform vec2 scale;
out vec3 w;
void main(){
 w=center+model*position;vec3 q=camera*(w-eye);
 gl_Position=vec4(q.xy*scale,1.00006*q.z-.0800024,q.z);
}`;
const fragment=`#version 300 es
precision highp float;
in vec3 w;
out vec4 pixel;
uniform vec3 paint,eye,pose;
uniform int material;
float noise(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.32);}
void main(){
 vec3 face=normalize(cross(dFdx(w),dFdy(w)));
 vec3 view=normalize(eye-w),light=normalize(vec3(.42,-.49,.86));
 float fog=clamp((distance(w,eye)-100.)/880.,0.,.72);
 vec3 base=paint;
 if(material>=2){
  float ndl=clamp(dot(face,light),0.,1.);
  float shiny=pow(max(dot(normalize(view+light),face),0.),material==3?17.:47.);
  float edge=pow(1.-max(dot(face,view),0.),3.);
  base=base*(.71+.47*ndl)+vec3(.73,.84,1.)*(shiny*(material==3?.125:.37)+.18*edge);
 }else{
  base*=.84+.19*abs(dot(face,light));
  if(material==1){
   base+=(noise(floor(w.xy*95.))-.50)*.045;
  }
  if(abs(w.z)<.12){
   vec2 p=w.xy-pose.xy+vec2(.12,-.15);
   float c=cos(pose.z),s=sin(pose.z);
   float ds=length((mat2(c,-s,s,c)*p)/vec2(2.79,1.04));
   base*=.4+.60*smoothstep(.58,1.11,ds);
  }
 }
 pixel=vec4(mix(base,vec3(.68,.79,.89),fog),1.);
}`;
function engine(canvas){
 const g=canvas.getContext('webgl2',{antialias:true,alpha:false});
 if(!g)throw Error('WebGL 2 tidak tersedia.');
 let p=g.createProgram();
 for(let [type,txt] of [[g.VERTEX_SHADER,vertex],[g.FRAGMENT_SHADER,fragment]]){
  const s=g.createShader(type);g.shaderSource(s,txt);g.compileShader(s);
  if(!g.getShaderParameter(s,g.COMPILE_STATUS))throw Error(g.getShaderInfoLog(s));g.attachShader(p,s)
 }
 g.linkProgram(p);if(!g.getProgramParameter(p,g.LINK_STATUS))throw Error(g.getProgramInfoLog(p));
 g.useProgram(p);g.enable(g.DEPTH_TEST);g.depthFunc(g.LEQUAL);g.clearColor(.62,.77,.90,1);
 const U=Object.fromEntries('model camera center eye scale pose paint material'.split(' ').map(x=>[x,g.getUniformLocation(p,x)]));
 let loc=g.getAttribLocation(p,'position');
 function decode(str){return Uint8Array.from(atob(str),c=>c.charCodeAt(0)).buffer}
 function buffer(v,i,colour,m){
  let vao=g.createVertexArray();g.bindVertexArray(vao);
  for(let [type,data] of [[g.ARRAY_BUFFER,v],[g.ELEMENT_ARRAY_BUFFER,i]]){
   let b=g.createBuffer();g.bindBuffer(type,b);g.bufferData(type,data,g.STATIC_DRAW);
  }
  g.enableVertexAttribArray(loc);g.vertexAttribPointer(loc,3,g.FLOAT,false,0,0);g.bindVertexArray(null);
  return {vao,colour,m,n:i.length,type:i instanceof Uint16Array?g.UNSIGNED_SHORT:g.UNSIGNED_INT};
 }
 let groups=meshes.map((group,j)=>group.map(([key,c,v,ix,wide])=>buffer(new Float32Array(decode(v)),wide?new Uint32Array(decode(ix)):new Uint16Array(decode(ix)),c,j===0?(key==='AsphaltRoad'?1:0):key==='Slick'?3:2)));
 function quad(x,y,w,h,z,c,m=0){return buffer(new Float32Array([x,y,z,x+w,y,z,x+w,y+h,z,x,y+h,z]),new Uint16Array([0,1,2,0,2,3]),c,m)}
 let ground=[quad(-1700,-2600,3500,3800,-.17,[.22,.38,.23])],test=[quad(-100,-72,900,144,0,[.23,.25,.28],1)];
 for(let j=0;j<750;j+=10)test.push(quad(j,-.07,4,.14,.008,[.84,.8,.74]));
 let skid=[test[0]];
 for(let side of [-1,1])for(let rad of [7.625,10.625]){
  let v=[],ix=[];
  for(let j=0;j<=112;j++){let a=j*Math.PI/56;for(let r of [rad,rad+.12])v.push(r*C(a),side*9.125+r*S(a),.008);
   if(j){let k=j*2;ix.push(k-2,k-1,k,k,k-1,k+1)}}
  skid.push(buffer(new Float32Array(v),new Uint16Array(ix),[1,1,1],0));
 }
 function draw(group,matrix=ID,center=[0,0,0]){
  g.uniformMatrix3fv(U.model,false,matrix);g.uniform3fv(U.center,center);
  for(let item of group){
   g.bindVertexArray(item.vao);g.uniform3fv(U.paint,item.colour);g.uniform1i(U.material,item.m);g.drawElements(g.TRIANGLES,item.n,item.type,0);
  }
 }
 return function render(a,t,lap,camera){
  let ratio=Math.min(devicePixelRatio||1,1.7),w=Math.round(canvas.clientWidth*ratio),h=Math.round(canvas.clientHeight*ratio);
  if(!w||!h)return;if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
  g.viewport(0,0,w,h);g.clear(g.COLOR_BUFFER_BIT|g.DEPTH_BUFFER_BIT);
  let yaw=a[5],r=mm(rz(yaw),mm(ry(a[4]),rx(a[3]))),xyz=[a[0],a[1],0],dir=[C(yaw),S(yaw),0];
  let at=(x,y,z)=>add(xyz,mv(rz(yaw),[x,y,z])),origin=dif(at(0,0,.343+Math.min(.115,Math.max(-.054,a[2]-lap.z0))),mv(r,[0,0,.33]));
  let eye,target=at(.08,0,.55),up=[0,0,1],angle=29;
  if(camera===1){eye=at(-8.9,.57,3.4);target=at(3.4,0,.53);angle=37}
  else if(camera===2){eye=add(origin,mv(r,[.60,0,1.12]));target=add(origin,mv(r,[26,0,.56]));angle=60}
  else if(camera===3){eye=at(-.02,0,43);target=xyz;up=dir;angle=43}
  else if(camera===4){eye=at(14-(a[24]%28),5.55,1.42);angle=2*Math.atan(2.22/Math.hypot(...dif(eye,target)))/R}
  else if(camera===5)eye=at(7.3*C(.42*t-.72),7.3*S(.42*t-.72),2.18);
  else eye=at(5.28,-5.68,1.8);
  const forward=unit(dif(target,eye)),right=unit(cross(forward,up)),u=cross(right,forward);
  let focus=1/Math.tan(angle*R/2);if(![2,3].includes(camera))focus*=Math.min(1,w/h/1.62);
  g.uniform2f(U.scale,focus*h/w,focus);g.uniform3fv(U.eye,eye);g.uniform3f(U.pose,a[0],a[1],yaw);
  g.uniformMatrix3fv(U.camera,false,[0,1,2].flatMap(i=>[right[i],u[i],forward[i]]));
  draw(ground);draw(lap.gp?groups[0]:lap.id==='SKIDPAD'?skid:test);
  draw(groups[1],r,origin);
  [[1.52,.80],[1.52,-.80],[-1.88,.78],[-1.88,-.78]].forEach(([x,y],j)=>{
   let pos=add(origin,mv(r,[x,y,(.368-origin[2]-r[2]*x-r[5]*y)/Math.max(.4,r[8])]));
   draw(groups[2],mm(r,mm(rz(R*a[10+j]),mm(rx(R*a[14+j]),ry(a[6+j])))),pos);
  });
 };
}
const num=(n,k=0)=>n.toFixed(k).replace('.',','),show=(id,v)=>$(id).textContent=v;
function clock(t){let m=Math.floor(t/60);return String(m).padStart(2,'0')+':'+String((t%60).toFixed(2)).padStart(5,'0')}
let lap,pos,run=false,prev=0,painter;
function routeView(canvas,main=false){
 let ctx=canvas.getContext('2d');
 if(main){canvas.width=canvas.clientWidth*1.5;canvas.height=canvas.clientHeight*1.5}
 const w=canvas.width,h=canvas.height,r=lap.gp?track:lap.rows.map(q=>q.a);
 let x0=Infinity,y0=Infinity,x1=-Infinity,y1=-Infinity;
 for(let [x,y] of r){x0=Math.min(x0,x);y0=Math.min(y0,y);x1=Math.max(x1,x);y1=Math.max(y1,y)}
 let k=.865*Math.min(w/Math.max(.1,x1-x0),h/Math.max(.1,y1-y0));
 const X=x=>w*.5+k*(x-(x0+x1)/2),Y=y=>h*.5-k*(y-(y0+y1)/2);
 const base=document.createElement('canvas');base.width=w;base.height=h;
 let b=base.getContext('2d');if(main){b.fillStyle='#142031';b.fillRect(0,0,w,h)}
 b.beginPath();for(let [x,y] of r)b.lineTo(X(x),Y(y));if(lap.gp)b.closePath();
 b.lineWidth=main?9:5;b.lineJoin='round';b.strokeStyle='#d0dae9';b.stroke();
 return a=>{ctx.clearRect(0,0,w,h);ctx.drawImage(base,0,0);ctx.beginPath();ctx.arc(X(a[0]),Y(a[1]),main?12:9,0,7);ctx.fillStyle='#ff254e';ctx.fill();ctx.strokeStyle='#fff';ctx.lineWidth=3;ctx.stroke()};
}
function pause(){run=false;show('play','Putar')}
function loadLap(data){
 pause();lap=data;pos=lap.t0;
 $('seek').min=pos;$('seek').max=lap.t1;
 show('total',clock(lap.t1));show('src',lap.example?'Demo · model numerik':'Rekaman Simscape');
 show('event',lap.example?'Hockenheim F  /  1 putaran':lap.id==='SMOKE'?'SMOKE  /  Lurus start visual':lap.id);
 show('tracklabel',lap.gp?'Hockenheim F':'Lintasan uji');
 show('sourceNote',lap.example?'FS01 EV · satu motor belakang · perhitungan Python, tanpa data lap aktual':lap.legacy?'Log 22 kanal · sudut roda dan pedal tidak direkam':'FS01 EV · satu motor belakang · gerak dari CSV Simscape');
 painter=routeView($('route'));
 if(!paint3D)paint2D=routeView($('fallback'),true);
 render()
}
function render(){
 const a=sample(lap,pos),cam=$('cam').selectedIndex;
 $('seek').value=pos;show('time',clock(pos));show('ct',paint3D?$('cam').options[cam].text:'Peta 2D');
 show('speed',num(a[18]));show('soc',num(a[19],3));show('motor',num(a[20],1));show('dc',num(a[21],1));
 show('dist',num(a[24],1)+' m');show('gas',lap.legacy?'—':num(100*a[22]));show('brake',lap.legacy?'—':num(100*a[23]));
 $('th').value=a[22];$('br').value=a[23];show('angles',lap.legacy?'—':num(a[10],1)+' / '+num(a[11],1));
 if(paint3D)paint3D(a,pos,lap,cam);else paint2D(a);
 painter(a);
}
function play(){
 if(run){pause();return}
 if(pos>=lap.t1)pos=lap.t0;
 run=true;show('play','Jeda');prev=performance.now();
}
function loop(t){
 if(run&&!document.hidden){pos=Math.min(lap.t1,pos+Math.max(0,Math.min(.35,(t-prev)/1000))*Number($('rate').value));render();if(pos>=lap.t1)pause()}
 prev=t;requestAnimationFrame(loop)
}
let paint3D=null,paint2D,notice='';
try{paint3D=engine($('scene'))}catch(err){
 $('scene').hidden=true;$('fallback').hidden=false;$('cam').disabled=true;
 notice='WebGL 2 tidak aktif. Peta dua dimensi dan telemetri tetap tersedia.';show('message',notice)
}
$('pick').onchange=async e=>{
 let file=e.target.files[0];if(!file)return;pause();
 try{let neo=parseCSV(await file.text(),file.name);loadLap(neo);show('message',notice)}
 catch(err){show('message',err.message)}finally{e.target.value=''}
};
$('demo').onclick=()=>{loadLap(parseCSV(demo,'GrandPrix.csv',true));show('message',notice)};
$('play').onclick=play;$('cam').onchange=render;
$('expand').onclick=()=>{document.body.classList.toggle('full');render()};
$('seek').oninput=()=>{pos=Number($('seek').value);render()};
window.onresize=()=>{if(!paint3D)paint2D=routeView($('fallback'),true);render()};
window.onkeydown=e=>{
 if(/INPUT|SELECT|BUTTON/.test(e.target.tagName))return;
 if(e.code==='Space'){e.preventDefault();play()}
 if(e.key.toLowerCase()==='c'){$('cam').selectedIndex=($('cam').selectedIndex+1)%6;render()}
};
loadLap(parseCSV(demo,'GrandPrix.csv',true));requestAnimationFrame(loop);
</script></body></html>
