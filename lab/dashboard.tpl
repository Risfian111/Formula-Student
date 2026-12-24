<!doctype html><html lang="id"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>FS01 · Analisis telemetri</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#101519;color:#f6f8f7;font:15px system-ui,Arial,sans-serif;--lime:#c7fa7c;--mut:#a7b7bc;--edge:#344047;font-variant-numeric:tabular-nums}
main{max-width:1300px;margin:auto;padding:0 4% 44px}header,.line,.ctrl,.legend{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap}header{border-bottom:1px solid var(--edge);padding:18px 0}
b.brand{font-style:italic;font-size:25px;font-weight:900;letter-spacing:-1px}.stripe{display:inline-block;background:var(--lime);width:28px;height:18px;transform:skewX(-24deg);border-left:6px solid #101519;box-shadow:-6px 0 0 var(--lime);margin:0 10px}
small,.mut,p{font-size:13px;color:var(--mut);line-height:1.6}h1{font-size:clamp(24px,3vw,38px);letter-spacing:-1px;line-height:1.1;margin:12px 0}h2{font-size:16px;margin:0}p{margin:6px 0}button,select,.file{border:1px solid #44535a;padding:9px 12px;border-radius:6px;background:#1d262b;color:inherit;font:inherit;font-size:14px;cursor:pointer}button:hover,.file:hover,select:hover{border-color:var(--lime)}
label.file{display:inline-block}button:focus-visible,select:focus-visible,.file:focus-within{outline:2px solid var(--lime)}
#file{position:absolute;opacity:0;width:1px;height:1px}
.intro{margin:25px 0 20px}.tag{letter-spacing:2px;font-size:11px;text-transform:uppercase;font-weight:700;color:var(--lime)}
#pick{min-width:185px}.stats,.panels,.bottom{display:grid;gap:14px}.stats{grid-template-columns:repeat(4,1fr);margin:16px 0}
article,.metric{border:1px solid var(--edge);background:#192126;border-radius:10px;padding:18px;min-width:0}.metric small{display:block}.metric strong{display:inline-block;font-size:clamp(24px,2.7vw,36px);letter-spacing:-1.1px;font-weight:600;margin:4px 6px 0 0}
.panels{grid-template-columns:1fr 1.6fr}canvas{width:100%;display:block}#track{height:250px}#graph{height:235px;cursor:crosshair;touch-action:pan-y}.legend{justify-content:flex-start;gap:16px;font-size:13px;margin:10px 0 0}.legend span:before{content:'';display:inline-block;height:8px;width:8px;background:var(--c);border-radius:8px;margin-right:6px}.ctrl{margin:14px 0 22px;flex-wrap:nowrap}.ctrl button{background:var(--lime);color:#192126;min-width:82px;font-weight:700}.ctrl input{accent-color:var(--lime);width:100%;min-width:20px}.ctrl output{white-space:nowrap;color:var(--mut)}
.bottom{grid-template-columns:1.3fr 1fr 1fr}table{border-collapse:collapse;width:100%;margin-top:10px;font-size:14px}th,td{text-align:right;padding:7px 2px;border-top:1px solid var(--edge)}th{font-size:12px;color:var(--mut);font-weight:500}th:first-child,td:first-child{text-align:left}.fill{width:100%;height:6px;border-radius:3px;background:#303e45;overflow:hidden}.fill i{display:block;height:100%;background:var(--lime)}.hl{color:var(--lime)}#msg{color:#fba887}footer{margin-top:20px}#end strong{font-size:24px;display:block;margin:15px 0 5px}
@media(max-width:820px){.stats{grid-template-columns:1fr 1fr}.panels,.bottom{grid-template-columns:1fr}article,.metric{padding:14px}.intro{margin-top:18px}#track{height:190px}#graph{height:210px}header small{display:none}.ctrl{font-size:12px;gap:5px}.ctrl button{min-width:62px}.line{gap:8px}.stats{gap:9px}.legend{gap:7px}.stripe{width:20px}#pick{width:100%}}
</style>
<main>
<header><div><b class="brand"><i class="stripe"></i>FS01</b>　<small>FORMULA STUDENT　 /　 EV · 1 MOTOR · RWD</small></div><label class="file">Buka CSV Simscape <input type="file" id="file" accept=".csv"></label></header>
<section class="line intro"><div><div class="tag" id="source"></div><h1 id="title"></h1><p id="description"></p></div><select id="pick" aria-label="Pilih pengujian"></select></section>
<div id="msg" role="alert"></div><div class="stats" id="stats"></div>
<div class="panels">
<article><div class="line"><h2>Jejak kendaraan</h2><small id="xy"></small></div><canvas id="track"></canvas><div class="line"><small id="speed"></small><small id="rpm"></small></div></article>
<article><div class="line"><h2>Telemetri</h2><select id="channel" aria-label="Pilih kanal"></select></div><canvas id="graph"></canvas><div class="legend" id="legend"></div></article>
</div>
<div class="ctrl"><button id="play">Putar</button><input type="range" min="0" id="slider" aria-label="Waktu"><output id="stamp"></output><select id="rate" aria-label="Kecepatan"><option value=".5">0,5×</option><option value="1" selected>1×</option><option value="2">2×</option><option value="5">5×</option></select></div>
<div class="bottom"><article><h2>Data setiap roda</h2><table id="wheels"></table><p id="shaft"></p></article><article><h2>Perbandingan rasio</h2><p>Model numerik · Akselerasi 75 m</p><table id="gear"></table></article><article id="end"></article></div>
<footer><p>Contoh berasal dari perhitungan numerik FormulaLab. Hasil Simscape baru muncul saat CSV dari START_FS dimuat. Angka performa belum dikorelasikan dengan pengukuran mobil. Data tetap di perangkat ini.</p></footer>
</main>
<script>
const pack=/*INPUT*/;
const $=id=>document.getElementById(id),fmt=(v,d=2)=>Number.isFinite(v)?v.toLocaleString('id-ID',{minimumFractionDigits:d,maximumFractionDigits:d}):'—',
names={accel:'Akselerasi 75 m',brake:'Pengereman 60 km/jam',coast:'Meluncur bebas',step:'Respons kemudi',bump:'Tonjolan roda kiri',split:'Grip asimetris',skidpad:'Skidpad',slalom:'Slalom',autocross:'Autocross',native:'Simscape · CSV lokal'},
colors=['#c7fa7c','#60d5ec','#ffa66d','#ccacff'],wheel=['FL','FR','RL','RR'];
const channels=[['Kecepatan · km/jam','speed_kmh'],['Torsi poros · Nm',...wheel.map(w=>w+'_drive_Nm')],['Arus · A','pack_A'],['Tegangan · V','pack_V'],['Torsi motor · Nm','motor_Nm'],['Percepatan · g','ax_g','ay_g'],['Suhu · °C','motor_C','battery_C'],['Beban ban · N',...wheel.map(w=>w+'_Fz_N')],['Suspensi · mm',...wheel.map(w=>w+'_travel_mm')],['Orientasi · °','roll_deg','pitch_deg']];
let d,k,n,pos,playing=false,prev=0,elapsed=0,ta=0,x0=0,tw=1,sel,plots;
for(let key in pack.data)$('pick').add(new Option(names[key],key));
function peak(a){return a.reduce((p,v)=>Math.max(p,Math.abs(v)),0)}
function stop(){playing=false;$('play').textContent='Putar'}
function load(){
stop(); k=$('pick').value;d=pack.data[k];n=d.time_s.length;ta=d.time_s[0];pos=Math.floor(n*.43);
$('source').textContent=k=='native'?'MATLAB · DATA IMPOR':'SIMULASI NUMERIK · FS01';
$('title').textContent=names[k];
const r=pack.results[k];
$('description').textContent=r?(r.screen_ok?'Pemeriksaan numerik terpenuhi':'Periksa hasil')+'   ·   '+fmt(r.distance_m,1)+' m   ·   '+fmt(r.seconds,3)+' s'+(k=='skidpad'?'   ·   Dua putaran kanan dan dua kiri':''):'Data hasil ekspor START_FS · '+n+' sampel';
const summary=[['Kecepatan puncak',peak(d.speed_kmh),'km/jam'],['Torsi motor puncak',peak(d.motor_Nm),'Nm'],['Arus puncak |I|',peak(d.pack_A),'A'],['SOC akhir',100*d.soc[n-1],'%']];
$('stats').innerHTML=summary.map(([l,v,u])=>'<div class="metric"><small>'+l+'</small><strong>'+fmt(v,2)+'</strong><span class="mut">'+u+'</span></div>').join('');
$('channel').innerHTML='';channels.forEach(([l,...keys],i)=>{if(keys.every(y=>d[y]))$('channel').add(new Option(l,i))});
$('slider').max=n-1;$('shaft').textContent='Torsi poros penggerak. FL dan FR adalah roda depan.';configure();
}
function configure(){sel=channels[+$('channel').value].slice(1);plots=sel.map(key=>d[key]);draw()}
function prep(id){
const can=$(id),w=can.clientWidth,h=can.clientHeight,b=window.devicePixelRatio||1;can.width=w*b;can.height=h*b;
const ctx=can.getContext('2d');ctx.scale(b,b);ctx.font='11px system-ui';ctx.lineJoin='round';ctx.lineCap='round';return [ctx,w,h]}
function line(c,pts,col,l=1){c.strokeStyle=col;c.lineWidth=l;c.beginPath();pts.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.stroke()}
function range(a){let lo=Infinity,hi=-Infinity;for(let v of a){if(v<lo)lo=v;if(v>hi)hi=v}return [lo,hi]}
function draw(){
$('slider').value=pos;$('stamp').textContent=fmt(d.time_s[pos])+' / '+fmt(d.time_s[n-1])+' s';
let [c,w,h]=prep('track'),[xl,xh]=range(d.x_m),[yl,yh]=range(d.y_m);
let s=Math.min((w-40)/Math.max(.01,xh-xl),(h-36)/Math.max(.01,yh-yl));
let xy=i=>[w/2+s*(d.x_m[i]-(xh+xl)/2),h/2-s*(d.y_m[i]-(yh+yl)/2)],pt=d.x_m.map((_,i)=>xy(i));
for(let i=16;i<w;i+=22)for(let j=15;j<h;j+=22){c.fillStyle='#35434b';c.fillRect(i,j,1.5,1.5)}
line(c,pt,'#465962',12);line(c,pt,'#202d32',8);line(c,pt.slice(0,pos+1),colors[0],3);
let [x,y]=xy(pos);c.translate(x,y);c.rotate(-d.yaw_deg[pos]*Math.PI/180);c.fillStyle='#fff';c.strokeStyle='#101519';c.lineWidth=1.8;
c.beginPath();c.moveTo(11,0);c.lineTo(-8,7);c.lineTo(-5,0);c.lineTo(-8,-7);c.closePath();c.fill();c.stroke();
$('xy').textContent='X '+fmt(d.x_m[pos],1)+'　Y '+fmt(d.y_m[pos],1)+' m';
$('speed').textContent=fmt(d.speed_kmh[pos],1)+' km/jam';$('rpm').textContent=fmt(d.motor_Nm[pos],1)+' Nm motor';
[c,w,h]=prep('graph');tw=w-63;x0=48;
let y0=14,ht=h-43,T=d.time_s[n-1]-ta;
let low=Math.min(0,...plots.map(a=>range(a)[0])),high=Math.max(0,...plots.map(a=>range(a)[1]));if(high-low<1e-8)high=low+1;
let X=i=>x0+tw*(d.time_s[i]-ta)/T,Y=v=>y0+ht*(high-v)/(high-low);
c.fillStyle='#a9babf';for(let j=0;j<5;j++){let v=low+(high-low)*j/4;line(c,[[x0,Y(v)],[w-11,Y(v)]],'#354249');c.textAlign='right';c.fillText(fmt(v,high-low<10?2:0),x0-8,Y(v)+4);c.textAlign='center';c.fillText(fmt(ta+T*j/4,1),x0+tw*j/4,h-8)}
plots.forEach((a,i)=>line(c,a.map((v,j)=>[X(j),Y(v)]),colors[i],2));
line(c,[[X(pos),y0],[X(pos),y0+ht]],'#fff');
plots.forEach((a,i)=>{c.fillStyle=colors[i];c.beginPath();c.arc(X(pos),Y(a[pos]),4,0,Math.PI*2);c.fill()});
$('legend').innerHTML=sel.map((key,i)=>'<span style="--c:'+colors[i]+'">'+(key.includes('_drive')||key.includes('_travel')||key.includes('_Fz')?key.slice(0,2):key.split('_')[0])+' '+fmt(d[key][pos])+'</span>').join('');
$('wheels').innerHTML='<tr><th>Roda</th><th>Torsi (Nm)</th><th>Fz (N)</th><th>Gerak (mm)</th></tr>'+wheel.map((q,i)=>'<tr><td>'+q+'</td><td class="'+(i>1?'hl':'')+'">'+fmt(d[q+'_drive_Nm'][pos],1)+'</td><td>'+fmt(d[q+'_Fz_N']?.[pos],0)+'</td><td>'+fmt(d[q+'_travel_mm']?.[pos],1)+'</td></tr>').join('');
}
function goto(t){let lo=0,hi=n-1;while(lo<hi){let i=(lo+hi)>>1;if(d.time_s[i]<t)lo=i+1;else hi=i}pos=lo;draw()}
function animate(t){if(!playing)return;elapsed+=(t-prev)*.001*(+$('rate').value);prev=t;goto(elapsed);if(pos>=n-1)stop();else requestAnimationFrame(animate)}
$('play').onclick=()=>{if(playing){stop();return}if(pos==n-1)pos=0;playing=true;prev=performance.now();elapsed=d.time_s[pos];$('play').textContent='Jeda';requestAnimationFrame(animate)};
$('slider').oninput=()=>{stop();pos=+$('slider').value;draw()};$('graph').onpointerdown=e=>{stop();goto(ta+(e.offsetX-x0)/tw*(d.time_s[n-1]-ta))};
$('channel').onchange=configure;$('pick').onchange=load;window.onresize=draw;
$('gear').innerHTML='<tr><th>Rasio</th><th>Waktu (s)</th><th>Energi (Wh)</th></tr>'+pack.ratios.filter((r,i)=>[0,1,3,5,8].includes(i)).map(r=>'<tr><td>'+fmt(r.ratio)+'</td><td>'+fmt(r.seconds,3)+'</td><td>'+fmt(r.net_Wh)+'</td></tr>').join('');
let e=pack.endurance;
$('end').innerHTML='<h2>Endurance numerik</h2>'+(e?'<p>Lintasan latihan berulang</p><strong>'+fmt(e.length_m/1000,2)+' km</strong><p>'+fmt(e.net_Wh/1000,3)+' kWh neto · '+fmt(e.seconds/60,1)+' menit</p><strong class="hl">'+fmt(e.soc*100)+'%</strong><div class="fill"><i style="width:'+e.soc*100+'%"></i></div><p>SOC akhir · kapasitas template 230 Ah</p>':'<p>Belum dijalankan untuk sesi ini.</p>');
$('file').onchange=async ev=>{
try{
let f=ev.target.files[0];if(!f)return;
let rows=(await f.text()).trim().split(/\r?\n/),heads=rows.shift().replace(/^\uFEFF/,'').split(','),o={};
let keys=['time_s','x_m','y_m','motor_Nm','pack_A','pack_V','soc','yaw_rad','roll_rad','pitch_rad',...wheel.map(w=>'shaft_'+w+'_Nm')];
if(rows.length<2||keys.some(q=>!heads.includes(q)))throw Error();
let idx=keys.map(q=>heads.indexOf(q));keys.forEach(q=>o[q]=[]);
for(let row of rows){let v=row.split(','),t=+v[idx[0]];if(o.time_s.length && t<=o.time_s.at(-1))throw Error();
keys.forEach((q,j)=>{let x=v[idx[j]];if(!x?.trim()||!Number.isFinite(+x))throw Error();o[q].push(+x)})}
// FS01_SOC_101. Legacy native CSV carries percentage points in soc.
if(!heads.includes("soc_pct"))o.soc=o.soc.map(x=>x/100);
if(o.soc.some(x=>x<0||x>1.001))throw Error();
for(let w of wheel)o[w+'_drive_Nm']=o['shaft_'+w+'_Nm'];
for(let a of ['yaw','roll','pitch'])o[a+'_deg']=o[a+'_rad'].map(x=>x*180/Math.PI);
o.speed_kmh=o.x_m.map((x,i)=>{let j=Math.max(0,i-1),l=Math.min(i+1,o.x_m.length-1);return 3.6*Math.hypot(o.x_m[l]-o.x_m[j],o.y_m[l]-o.y_m[j])/(o.time_s[l]-o.time_s[j])});
pack.data.native=o;if(!$('pick').querySelector('[value=native]'))$('pick').add(new Option(names.native,'native'));$('pick').value='native';$('msg').textContent='';load();
}catch(err){$('msg').textContent='File tidak sesuai. Gunakan CSV hasil START_FS dengan kolom standar dan waktu yang meningkat.'}
};
$('pick').value='skidpad';load();
</script></html>
