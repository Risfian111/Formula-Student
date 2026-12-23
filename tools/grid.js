const $=id=>document.getElementById(id),S=Math.sin,C=Math.cos,PI=Math.PI,R=PI/180;
const plus=(a,b)=>a.map((v,k)=>v+b[k]),minus=(a,b)=>a.map((v,k)=>v-b[k]),mul=(a,b)=>a.map(x=>x*b),dot=(a,b)=>a.reduce((s,v,k)=>s+v*b[k],0);
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],unit=a=>mul(a,1/(Math.hypot(...a)||1));
const ID=[1,0,0,0,1,0,0,0,1],rx=t=>[1,0,0,0,C(t),S(t),0,-S(t),C(t)],ry=t=>[C(t),0,-S(t),0,1,0,S(t),0,C(t)],rz=t=>[C(t),S(t),0,-S(t),C(t),0,0,0,1];
const mv=(m,v)=>[0,1,2].map(j=>m[j]*v[0]+m[j+3]*v[1]+m[j+6]*v[2]),mm=(m,n)=>[0,3,6].flatMap(i=>mv(m,n.slice(i,i+3)));
const color=h=>[0,2,4].map(i=>parseInt(h.slice(i,i+2),16)/255),clamp=(q,a,b)=>Math.max(a,Math.min(b,q));
const N=info.drivers.length,ai=info.drivers.findIndex(q=>q.no===info.planner),L=track.length;
let focus=ai,now=-3,playing=false,labels=true,line=false,draw3D,csv,groups=[],lastTime=0,ready=false,buttons=[],turn=0;
const styles=info.drivers.map(p=>[p.base,p.accent,p.trim].map(color)),res=info.drivers.map(a=>info.results.find(b=>b.no===a.no));
const w=$('gl'),hud=$('hud'),map=$('map'),ctx=hud.getContext('2d'),mc=map.getContext('2d');
function circuit(s,y=0,z=.10){
 let a=(s%L+L)%L,u=a/track.ds,i=Math.min(track.route.length-1,Math.floor(u)),j=(i+1)%track.route.length;
 let f=(a-i*track.ds)/(j===0?L-i*track.ds:track.ds),p=track.route[i],q=track.route[j];
 return [p[0]+(q[0]-p[0])*f-y*(p[3]+(q[3]-p[3])*f),p[1]+(q[1]-p[1])*f+y*(p[2]+(q[2]-p[2])*f),z];
}
function parseRows(text){
 const lines=text.trim().split(/\r?\n/),names=lines.shift().split(',');
 if(names.length!==30||names[10]!=='x_m'||names[13]!=='yaw_deg'||lines.length%N!==0)throw Error('Format data grid berubah.');
 for(let j=0;j<N;j++)groups.push([]);
 for(let i=0;i<lines.length;i++){
  let a=lines[i].split(','),j=i%N;if(a[1]!==info.drivers[j].no)throw Error('Susunan peserta keliru.');
  const b=a.map(Number),rows=groups[j],last=rows[rows.length-1];
  if(!b.every(Number.isFinite)||last&&last[0]>=b[0])throw Error('Data tidak valid.');
  for(let k=25;k<29;k++)b[k+5]=last?last[k+5]+.5*(b[k]+last[k])*(PI/30)*(b[0]-last[0]):0;
  rows.push(b);
 }
}
function sample(j,t){
 const r=groups[j],q=clamp(t/info.sample_s-1,0,r.length-1),i=Math.floor(q),a=r[i],b=r[Math.min(i+1,r.length-1)];
 return a.map((v,k)=>(k===4||k===5||k===7||k===9)?v:v+(q-i)*(b[k]-v))
}
function view(a,cam,aspect,t,cars){
 const angle=a[13]*R,s=a[2],base=[a[10],a[11],0],at=(x,y,z)=>plus(base,mv(rz(angle),[x,y,z]));
 let eye,look=at(1,0,.5),up=[0,0,1],fov=36;
 if(cam===0){eye=at(-13.5,-3.85,5.2);look=at(8,.48,.33);fov=31}
 if(cam===1){eye=at(-8.36,.02,2.28);look=at(4,0,.39);fov=36}
 if(cam===2){eye=at(6.25,-5.02,1.65);look=at(.18,0,.56);fov=28}
 if(cam===3){eye=at(.53,0,1.095);look=at(20,0,-.52);fov=57}
 if(cam===4){const side=a[3]>0?-1:1;eye=circuit(Math.floor(s/57)*57+29,side*8.35,2.14);look=at(0,0,.47);fov=2*Math.atan(3.4/Math.hypot(...minus(look,eye)))/R}
 if(cam===5){eye=circuit(s-24,-8,29);look=circuit(s+8,0,.1);fov=48}
 if(cam===8){
  const leader=Math.max(...cars.filter((v,j)=>res[j].finish_s>t||!res[j].finish_s).map(v=>v[2]),0-L);
  const pos=leader> -L?leader:s;
  eye=circuit(pos+12.5,-2.5,3.88);look=circuit(pos-6,0,.58);fov=30
 }
 if(cam===6){eye=at(7.84*C(t*.47),7.84*S(t*.47),2.24);look=at(0,0,.51);fov=33}
 if(cam===7){eye=at(-.01,0,46);look=at(0,0,0);up=[C(angle),S(angle),0];fov=62}
 const fw=unit(minus(look,eye)),rt=unit(cross(fw,up)),u=cross(rt,fw);
 let scale=1/Math.tan(fov*R/2);if([0,1,2,4,6,8].includes(cam))scale*=Math.min(1,aspect/1.48);
 return {eye,fw,rt,u,scale,aspect,project(p){let v=minus(p,eye),z=dot(v,fw);return z<=.15?null:[(.5+.5*dot(v,rt)*scale/aspect/z)*hud.width,(.5-.5*dot(v,u)*scale/z)*hud.height,z]}}
}
const VS=`#version 300 es
precision highp float;
layout(location=0)in vec3 pos;
layout(location=1)in vec2 uv;
layout(location=2)in vec4 rgba;
uniform mat3 model,camera;
uniform vec3 eye,center,base,accent,trim;
uniform vec2 zoom;
out vec3 p,albedo;out vec2 tex;
flat out int kind;
void main(){
 p=model*pos+center;
 vec3 q=camera*(p-eye);
 gl_Position=vec4(q.xy*zoom,1.000135*q.z-.081,q.z);
 tex=uv; kind=int(rgba.w+.5);
 albedo=kind==10?base:kind==11?accent:kind==12?trim:rgba.xyz/255.;
}`;
const FS=`#version 300 es
precision highp float;
precision highp int;
uniform vec3 eye;
uniform vec4 poses[12];
uniform int number;
uniform float lightCount;
uniform sampler2D atlas;
in vec3 p,albedo;in vec2 tex;
flat in int kind;
out vec4 frag;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1099,.1187));q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
float lines(float f,float w){return smoothstep(.0,w,abs(fract(f)-.5));}
void main(){
 vec3 n=normalize(cross(dFdx(p),dFdy(p))),v=normalize(eye-p),sun=normalize(vec3(.4,-.54,.88));
 float dist=distance(p,eye),fade=1.-smoothstep(44.,160.,dist),lam=clamp(dot(n,sun),0.,1.);
 vec3 c=albedo*(.74+.38*lam);
 if(kind>=20&&kind<40){
  vec2 uv=vec2(clamp(tex.x,.001,.999),(float(kind-20)+1.-clamp(tex.y,.01,.99))/16.);
  c=texture(atlas,uv).rgb*.97;
 }else if(kind>=40){
  c=lightCount>float(kind-40)?vec3(1,.071,.031):vec3(.185,.036,.041);
 }else if(kind==1){
  float l=tex.y,s=tex.x;
  float grit=hash(floor(p.xy*236.))-.5;
  float band=grain(vec2(s*.023,l*2.67));
  float tires=max(exp(-pow(abs(abs(l)-.87)*3.,2.)),.74*exp(-pow(abs(abs(l)-3.9)*2.7,2.)));
  c=albedo*(.89+.083*band-.18*tires+.094*grain(p.xy*.42)+.22*grit*fade);
  c+=vec3(.075,.08,.09)*pow(1.-abs(v.z),5.)*band;
  c*=.98+.02*smoothstep(.005,.058,abs(fract(l/3.4)-.5));
  if(dist<90.&&abs(l)>4.78&&hash(floor(p.xy*39.))>.978)c*=.6;
 }else if(kind==2||kind==3){
  float g=grain(p.xy*.56)*.10+grain(p.xy*9.)*.045+(hash(floor(p.xy*138.))-.5)*fade*.29;
  c=albedo*(.92+g+.08*step(.5,fract(p.x*.088)));
 }else if(kind==4){
  float spec=grain(vec2(p.x*.12+p.y*.092,p.z*.57));
  c=albedo*(.7+.6*spec)+vec3(.16,.19,.21)*pow(1.-abs(dot(n,v)),2.);
  c*=.65+.35*smoothstep(.012,.03,abs(fract(p.z*.76)-.5));
 }else if(kind==5){
  c=albedo*(.69+.46*lam+.29*grain(p.xy*3.6)+.18*grain(p.xz*23.));
 }else if(kind==6){
  vec2 k=vec2(tex.x+tex.y,tex.x-tex.y)*6.8;
  if(dist>86.||(lines(k.x,.074)>.62&&lines(k.y,.081)>.60))discard;
  c=mix(vec3(.32,.35,.36),vec3(.5,.56,.6),smoothstep(12.,62.,dist));
 }else if(kind==7){c=albedo;}
 else if(kind>=10){
  float rim=pow(1.-clamp(abs(dot(n,v)),0.,1.),3.2);
  float shine=max(0.,dot(n,normalize(v+sun)));
  vec3 rr=reflect(-v,n);
  float gloss=kind==14?.14:kind==13?.37:.88;
  float sky=smoothstep(.0,.26,rr.z);
  c=albedo*(.6+.57*lam)+vec3(.67,.79,1.)*(.21*rim+.116*sky+.04)*gloss;
  c+=vec3(.95,.93,.87)*pow(shine,kind==14?15.:67.)*gloss*.89;
  if(kind==14)c+=vec3(.035)*grain(p.xy*87.);
  c*=.65+.35*smoothstep(.014,.56,p.z);
 }
 if(p.z<.07 && kind<10){
  float shade=1.;
  for(int j=0;j<12;j++){
   if(j>=number)break;
   vec4 a=poses[j];vec2 d=p.xy-a.xy;
   if(dot(d,d)<21.){
    vec2 y=mat2(a.z,-a.w,a.w,a.z)*(d+vec2(.27,-.32));
    vec2 b=abs(y)-vec2(1.94,.63);
    shade=min(shade,.33+.67*smoothstep(.06,.63,length(max(b,vec2(0.)))));
    vec2 x=mat2(a.z,-a.w,a.w,a.z)*d;float e=length((abs(x-vec2(-.18,0.))-vec2(1.7,.795))/vec2(.47,.23));
    shade=min(shade,.19+.81*smoothstep(.42,1.35,e));
   }
  }
  if(kind==1&&abs(tex.y)<7.9){float s=tex.x;c*=1.-.27*(1.-smoothstep(.51,.93,abs(s-16.1)));}
  c*=shade;
 }
 float fog=smoothstep(39.,565.,dist);
 frag=vec4(mix(c,vec3(.77,.847,.893),fog),1.);
}`;
const SKYV=`#version 300 es
out vec2 q;
void main(){q=vec2((gl_VertexID<<1)&2,gl_VertexID&2)*2.-1.;gl_Position=vec4(q,.999999,1.);}`;
const SKYF=`#version 300 es
precision highp float;
in vec2 q;uniform mat3 camera;uniform vec2 zoom;out vec4 frag;
float hash(vec2 x){vec3 p=fract(vec3(x.xyx)*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float n(vec2 p){vec2 i=floor(p),t=smoothstep(vec2(.0),vec2(1.),fract(p));return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),t.x),t.y);}
void main(){
 vec3 v=normalize(transpose(camera)*vec3(q/zoom,1.));
 vec3 c=mix(vec3(.80,.856,.905),vec3(.15,.465,.76),sqrt(clamp(v.z*1.48,.0,1.)));
 vec2 p=v.xy/max(.09,v.z)*1.56;
 float clouds=smoothstep(.49,.79,.54*n(p)+.25*n(2.3*p)+.13*n(5.4*p)+.08*n(12.*p));
 c=mix(c,vec3(.98,.97,.955),clouds*.91*smoothstep(.04,.3,v.z));
 if(v.z<-.004)c=mix(vec3(.72,.80,.83),vec3(.285,.447,.232),smoothstep(-.005,.054,-v.z));
 frag=vec4(c,1.);
}`;
async function unpack(index){
 const bytes=Uint8Array.from(atob(encoded[index]),c=>c.charCodeAt(0));encoded[index]='';
 const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate'));
 return new Response(stream).arrayBuffer()
}
function renderer(g,arena,vehicles){
 function program(a,b){
  const p=g.createProgram();
  for(const [k,s] of [[g.VERTEX_SHADER,a],[g.FRAGMENT_SHADER,b]]){
   let shader=g.createShader(k);g.shaderSource(shader,s);g.compileShader(shader);
   if(!g.getShaderParameter(shader,g.COMPILE_STATUS))throw Error(g.getShaderInfoLog(shader));
   g.attachShader(p,shader)
  }
  g.linkProgram(p);if(!g.getProgramParameter(p,g.LINK_STATUS))throw Error(g.getProgramInfoLog(p));return p
 }
 const p=program(VS,FS),sky=program(SKYV,SKYF);
 const loc=(a,name)=>g.getUniformLocation(a,name);
 const u=Object.fromEntries('model center base accent trim eye number lightCount atlas'.split(' ').map(k=>[k,loc(p,k)]));
 u.poses=loc(p,'poses[0]');
 function mesh(buff,spec){
  let k=0;
  return spec.map(([b,d,v,i])=>{
   const vao=g.createVertexArray();g.bindVertexArray(vao);
   for(let [mode,n] of [[g.ARRAY_BUFFER,v*24],[g.ELEMENT_ARRAY_BUFFER,i*4]]){
    const glb=g.createBuffer();g.bindBuffer(mode,glb);g.bufferData(mode,new Uint8Array(buff,k,n),g.STATIC_DRAW);k+=n
   }
   g.enableVertexAttribArray(0);g.vertexAttribPointer(0,3,g.FLOAT,false,24,0);
   g.enableVertexAttribArray(1);g.vertexAttribPointer(1,2,g.FLOAT,false,24,12);
   g.enableVertexAttribArray(2);g.vertexAttribPointer(2,4,g.UNSIGNED_BYTE,false,24,20);
   return {vao,b,d,i,m:typeof b==='number'?circuit((b+.5)*L/track.sectors):null}
  })
 }
 const terrain=mesh(arena,track.batches),rig=mesh(vehicles,fleet);
 const a=document.createElement('canvas');a.width=1024;a.height=2048;
 const z=a.getContext('2d');z.textAlign='center';z.textBaseline='middle';
 track.signs.forEach(([word,bg,fg],j)=>{
  const y=128*j;
  z.fillStyle='#'+bg;z.fillRect(0,y,a.width,128);
  z.font='italic 900 92px Arial';z.fillStyle='#'+fg;
  z.save();z.translate(512,y+68);z.scale((j>=8&&j<11?722:823)/z.measureText(word).width,1);
  z.fillText(word,0,0);z.restore();
  if(j<8||j===13){z.fillRect(23,y+22,7,84);z.fillRect(992,y+22,7,84)}
 });
 const texture=g.createTexture();g.bindTexture(g.TEXTURE_2D,texture);
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,a);g.generateMipmap(g.TEXTURE_2D);
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR);
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MAG_FILTER,g.LINEAR);
 function draw(m){g.bindVertexArray(m.vao);g.drawElements(g.TRIANGLES,m.i,g.UNSIGNED_INT,0)}
 function transform(r,c){g.uniformMatrix3fv(u.model,false,r);g.uniform3fv(u.center,c)}
 function setCamera(pr,V){
  g.useProgram(pr);
  g.uniform2f(loc(pr,'zoom'),V.scale/V.aspect,V.scale);
  g.uniformMatrix3fv(loc(pr,'camera'),false,[0,1,2].flatMap(i=>[V.rt[i],V.u[i],V.fw[i]]));
 }
 return (cars,V,t)=>{
   g.viewport(0,0,w.width,w.height);g.clear(g.COLOR_BUFFER_BIT|g.DEPTH_BUFFER_BIT);g.disable(g.DEPTH_TEST);
   setCamera(sky,V);g.bindVertexArray(null);g.drawArrays(g.TRIANGLES,0,3);g.enable(g.DEPTH_TEST);g.depthFunc(g.LEQUAL);
   setCamera(p,V);g.uniform1i(u.atlas,0);g.uniform3fv(u.eye,V.eye);g.uniform1i(u.number,N);
   g.uniform1f(u.lightCount,t>=0?0:Math.min(5,1+Math.floor((t+3)*2)));
   g.uniform4fv(u.poses,cars.flatMap(b=>[b[10],b[11],C(b[13]*R),S(b[13]*R)]));transform(ID,[0,0,0]);
   for(let m of terrain){
     let v=minus(m.m,V.eye),distance=Math.hypot(...v);
     if(distance>[490,248,149][m.d]||dot(v,V.fw)<-85)continue;draw(m)
   }
   cars.forEach((b,j)=>{
    const x=[b[10],b[11],0],v=minus(x,V.eye),dist=Math.hypot(...v);
    if(dot(v,V.fw)<-3.3||dist>395)return;
    let k=dist<17?0:dist<34?2:dist<70?4:6;
    const r=mm(rz(b[13]*R),mm(ry(b[14]*R),rx(b[15]*R)));
    const orig=minus([x[0],x[1],.344+clamp(b[12],-.04,.09)],mv(r,[0,0,.33]));
    const colors=styles[j];g.uniform3fv(u.base,colors[0]);g.uniform3fv(u.accent,colors[1]);g.uniform3fv(u.trim,colors[2]);
    transform(r,orig);draw(rig[k]);
    [[1.52,.8],[1.52,-.8],[-1.88,.78],[-1.88,-.78]].forEach(([dx,dy],a)=>{
      const pos=plus(orig,mv(r,[dx,dy,(.367-orig[2]-r[2]*dx-r[5]*dy)/Math.max(.4,r[8])]));
      transform(mm(r,mm(rz(a<2?b[23+a]*R:0),ry(b[30+a]))),pos);draw(rig[k+1])
    })
   })
 }
}
const fmt=(x,n=0)=>x.toFixed(n).replace('.',','),clock=s=>{
 const u=Math.round(Math.abs(s)*100);
 return (s<-.001?'−':'')+Math.floor(u/6000)+':'+String(Math.floor(u/100)%60).padStart(2,'0')+'.'+String(u%100).padStart(2,'0')
};
const txt=(id,value)=>{if($(id).textContent!==value)$(id).textContent=value};
function routeMap(c,states,big=false){
 const d=c.canvas,w=d.width,h=d.height;
 c.clearRect(0,0,w,h);let sc=Math.min(w/972,h/1586),ox=w*.5-104*sc,oy=h*.5-718*sc;
 c.beginPath();for(let [x,y] of track.route)c.lineTo(ox+x*sc,oy-y*sc);c.closePath();c.lineWidth=big?5:6;c.strokeStyle='#94a4b7';c.stroke();
 for(let j of [...states.keys()].sort((a,b)=>(a===focus)-(b===focus))){
  const b=states[j],x=ox+b[10]*sc,y=oy-b[11]*sc,sel=j===focus;
  c.beginPath();c.arc(x,y,sel?12:8,0,2*PI);c.fillStyle='#'+info.drivers[j][sel?'accent':'trim'];c.fill();c.lineWidth=sel?4:2;c.strokeStyle=sel?'white':'#122238';c.stroke()
 }
}
function planAt(t){
 let a=null;for(const p of plans){if(p[0]>t)break;a=p}return a
}
function overlay(cars,V,ratio,cam,t){
 ctx.clearRect(0,0,hud.width,hud.height);
 let p=planAt(t),sel=cars[focus];
 if(line&&p&&p[4]==='path'&&focus===ai){
  let s=p[1],n=info.step_m,lat=info.lanes_m;
  ctx.beginPath();let started=false;
  for(let j=0;j<3;j++)for(let k=0;k<52;k++){
   let a=k/52,b=a*a*(3-2*a),l=lat[p[5+j]]*(1-b)+lat[p[6+j]]*b;
   const pt=s+(j+a)*n;if(pt<sel[2]+(cam===1?7:3.6))continue;
   let u=V.project(circuit(pt,l,.102));if(!u||u[2]>137){started=false;continue}
   if(started)ctx.lineTo(u[0],u[1]);else ctx.moveTo(u[0],u[1]);started=true;
  }
  ctx.lineWidth=6*ratio;ctx.strokeStyle='#041b29ad';ctx.stroke();
  ctx.lineWidth=3.1*ratio;ctx.strokeStyle='#50ffbe';ctx.setLineDash([13*ratio,6*ratio]);ctx.stroke();ctx.setLineDash([])
 }
 if(labels){
  let shown=[];
  for(let k of [...cars.keys()].sort((a,b)=>Math.abs(cars[a][2]-sel[2])-Math.abs(cars[b][2]-sel[2]))){
   if(k===focus&&cam!==7&&cam!==5&&cam!==0&&cam!==8)continue;
   let b=cars[k],z=V.project([b[10],b[11],1.45]);
   if(!z||z[2]>99||z[2]<3.7)continue;
   let x=z[0],y=z[1]-10*ratio;
   if(shown.some(([a,c])=>Math.abs(a-x)<44*ratio&&Math.abs(c-y)<26*ratio))continue;
   shown.push([x,y]);ctx.save();ctx.translate(x,y);ctx.scale(ratio,ratio);
   ctx.fillStyle='#071122e9';ctx.fillRect(-17,-21,34,21);
   ctx.fillStyle='#'+info.drivers[k].trim;ctx.fillRect(-17,-21,4,21);
   ctx.fillStyle=k===focus?'#76ffdc':'white';ctx.font='bold 12px Arial';ctx.textAlign='center';ctx.fillText(info.drivers[k].no,1,-6);
   ctx.beginPath();ctx.moveTo(-4,1);ctx.lineTo(4,1);ctx.lineTo(0,6);ctx.fill();ctx.restore()
  }
 }
}
function render(){
 if(!ready)return;
 let scale=Math.min(1.6,window.devicePixelRatio||1,1728/Math.max(1,w.clientWidth));
 let width=Math.round(w.clientWidth*scale),height=Math.round(w.clientHeight*scale);
 if(!width||!height)return;
 if(w.width!==width||w.height!==height){w.width=hud.width=width;w.height=hud.height=height}
 let cars=groups.map((_,j)=>sample(j,now)),a=cars[focus],cam=$('cam').selectedIndex,V=view(a,cam,width/height,now,cars);
 if(draw3D){draw3D(cars,V,now);overlay(cars,V,scale,cam,now)}else routeMap(ctx,cars,true);
 routeMap(mc,cars);
 const done=q=>res[q].finish_s!=null&&now>=res[q].finish_s;
 let order=[...cars.keys()].sort((i,j)=>done(i)&&done(j)?res[i].finish_s-res[j].finish_s:done(i)?-1:done(j)?1:cars[j][2]-cars[i][2]);
 for(let j=0;j<N;j++){
  const ix=order[j],p=info.drivers[ix],btn=buttons[j];btn.dataset.car=ix;
  btn.classList.toggle('active',ix===focus);btn.style.setProperty('--l','#'+p.trim);
  if(btn.dataset.shown!==p.no){
    const num=btn.querySelector('strong');num.textContent=p.no;
    const name=document.createElement('span');name.style.font='inherit';name.textContent=' '+p.name;num.append(name);
    btn.dataset.shown=p.no;
  }
  btn.lastChild.textContent=done(ix)?'FIN':j?'+'+fmt(cars[order[0]][2]-cars[ix][2]):'P1'
 }
 const driver=info.drivers[focus];
 txt('no',driver.no);txt('pilot',driver.name);txt('style',driver.style);
 $('no').style.setProperty('--lc','#'+driver.base);$('no').style.setProperty('--ac','#'+driver.accent);
 $('no').style.color=driver.no==='19'?'#111c33':'white';
 $('seek').value=now;txt('timer',clock(done(focus)?res[focus].finish_s:now));txt('t0',clock(now));
 txt('progress',done(focus)?'FINIS  /  P'+(order.indexOf(focus)+1):now<0?'START':'LAP 1 / 1  ·  '+fmt(clamp(100*a[2]/L,0,100))+'%');
 txt('v',fmt(a[16]));txt('th',fmt(100*a[17]));txt('br',fmt(a[18]*100));txt('trq',fmt(a[19],1));txt('pow',fmt(a[20]*a[21]*.001,1));txt('soc',fmt(a[22]*100,2));txt('lat',fmt(a[3],2));
 $('gas').value=a[17];$('brake').value=a[18];
 const p=planAt(now),last=info.events.filter(e=>e.time_s<=now&&now-e.time_s<2.45).pop();
 let message=now<0?'Start dalam '+Math.ceil(-now)+' detik':now<1?'MULAI':last?'#'+last.car+' menyalip #'+last.other+'   ·   P'+last.position:'';
 if(line&&p&&focus===ai)message='A*  /  '+(p[4]==='path'?['Kanan','Tengah','Kiri'][p[2]]:p[4]==='follow'?'Ikuti lawan':p[4]==='corner'?'Jaga tikungan':'Tahan jalur')+'  ·  '+p[3]+' simpul';
 if(now>=info.duration_s-.001)message='FINIS   /   P1   #'+info.results[0].no+'   ·   '+clock(info.results[0].finish_s);
 txt('notice',message);txt('planStat',focus===ai&&p?'A*  ·  '+p[3]+' simpul terakhir  /  '+(a[7]?'jaga jarak':'target '+fmt(a[6])+' km/jam'):driver.style+'  ·  '+fmt(a[29])+' Wh')
}
function run(active){
 if(active&&now>=info.duration_s)now=-3;
 playing=active;lastTime=performance.now();$('play').textContent=active?'Ⅱ   Jeda':'▶   Putar';render()
}
function loop(stamp){
 if(!document.hidden&&playing){
  now=Math.min(info.duration_s,now+clamp((stamp-lastTime)/1000,0,.4)*Number($('rate').value));
  if(now>=info.duration_s)run(false);else render()
 }
 lastTime=stamp;requestAnimationFrame(loop)
}
function pick(k){
 focus=k;if($('cam').selectedIndex===8)$('cam').selectedIndex=0;if(k!==ai){line=false;$('lines').classList.remove('on')}render()
}
function jump(a,offset,cb){
 if(!a.length)return;
 let e=a.find(x=>x[0]-offset>now+.2)||a[0];now=e[0]-offset;cb(e);run(true)
}
function bind(){
 $('seek').max=info.duration_s;txt('t1',clock(info.duration_s));txt('length',fmt(L/1000,3)+' km');
 for(let i=0;i<N;i++){
  let b=document.createElement('button');b.className='car';b.innerHTML='<b>'+(i+1)+'</b><i></i><strong></strong><span></span>';b.onclick=()=>pick(+b.dataset.car);
  $('ranks').append(b);buttons.push(b)
 }
 for(let p of info.events){
  let q=document.createElement('i');q.style.left=(p.time_s+3)/(info.duration_s+3)*100+'%';$('ticks').append(q)
 }
 $('play').onclick=()=>run(!playing);$('start').onclick=()=>{now=-3;run(false)};
 $('seek').oninput=()=>{now=+$('seek').value;render()};
 $('cam').onchange=render;
 $('lines').onclick=()=>{line=!line;focus=ai;$('lines').classList.toggle('on',line);if(line&&now<3)now=3.85;if(line&&$('cam').selectedIndex===8)$('cam').selectedIndex=5;render()};
 $('pass').onclick=()=>jump(info.events.map(p=>[p.time_s,p.car]),1.65,e=>{pick(info.drivers.findIndex(d=>d.no===e[1]));$('cam').selectedIndex=5});
 $('move').onclick=()=>jump(plans.filter(p=>p[2]!==p[5]),.2,()=>{focus=ai;line=true;$('lines').classList.add('on');$('cam').selectedIndex=5});
 $('names').onclick=()=>{labels=!labels;$('names').classList.toggle('on',labels);render()};
 $('wide').onclick=()=>{const on=document.body.classList.toggle('wide');txt('wide',on?'Normal':'Perbesar');render()};
 $('down').onclick=()=>{
  const link=document.createElement('a');link.download='grid.csv';link.href=URL.createObjectURL(new Blob([csv],{type:'text/csv'}));link.click();setTimeout(()=>URL.revokeObjectURL(link.href),4000)
 };
 window.addEventListener('resize',render);
 window.addEventListener('keydown',e=>{
   if(e.code==='KeyC'){$('cam').selectedIndex=($('cam').selectedIndex+1)%9;render()}
   if(e.code==='Space'&&!['SELECT','INPUT'].includes(e.target.tagName)){e.preventDefault();run(!playing)}
   if(e.key>='1'&&e.key<='8'&&Number(e.key)<=N)pick(Number(e.key)-1)
 })
}
async function init(){
 try{
  const [a,b,c]=await Promise.all([unpack(0),unpack(1),unpack(2)]);csv=new TextDecoder().decode(c);parseRows(csv);
  const g=w.getContext('webgl2',{antialias:true,alpha:false,preserveDrawingBuffer:true});
  if(g)draw3D=renderer(g,a,b);else{$('cam').disabled=true;$('cam').options[0].text='Peta 2D';$('cam').title='WebGL 2 tidak aktif'}
  bind();ready=true;render();$('load').hidden=true;requestAnimationFrame(loop)
 }catch(e){txt('load','Gagal membuka replay. Gunakan Chrome atau Edge dengan WebGL 2. '+e.message);console.error(e)}
}
init();
