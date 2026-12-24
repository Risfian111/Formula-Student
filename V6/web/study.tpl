<!doctype html>
<html lang="id">
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>FormulaLab V6 · Studi strategi</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#0c121c;color:#edf2f7;font:15px/1.5 "Segoe UI",system-ui,sans-serif;font-variant-numeric:tabular-nums}
main{max-width:1190px;margin:auto;padding:0 36px 35px}header,.bar,.foot,.switch{display:flex;align-items:center;flex-wrap:wrap;gap:12px}
header{padding:21px 0;border-bottom:1px solid #364051;font-weight:700}header svg{width:40px}header b{font-style:italic;font-size:20px;letter-spacing:-.7px}header i{color:#ff4354}header span{color:#a3b7cb;font-weight:500;margin-left:auto}
small,.kicker{font-weight:700;text-transform:uppercase;letter-spacing:1.5px;color:#96aeca;font-size:11px}
.kicker{color:#63e7cb;margin:30px 0 5px} h1,h2,p{margin:0}h1{font-size:clamp(28px,4vw,42px);line-height:1.16;letter-spacing:-1.1px}
p{color:#adbed0}h2{font-size:19px;letter-spacing:-.25px}button{font:inherit;background:#192434;color:#cddbea;cursor:pointer;border:1px solid #34435b;padding:9px 14px;border-radius:6px;transition:.15s}
button:hover{background:#29384d}button:focus-visible{outline:3px solid #f7c452}button[aria-pressed=true]{background:#bdf9e9;color:#10231f;border-color:transparent;font-weight:700}
.bar{margin:25px 0 12px}.bar p{margin-left:auto}.switch{gap:6px}.kpi{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}
article,section{background:#131d2b;border:1px solid #283649;border-radius:10px;padding:17px 20px}article strong{display:block;font-size:26px;line-height:1.6}article p{font-size:14px}
.full{display:grid;grid-template-columns:minmax(0,1.45fr) minmax(0,1fr);gap:12px;margin-top:12px}
#plot{width:100%;display:block;overflow:visible}#plot text{font-family:inherit;font-size:13px;fill:#9fb2cb}
#plot .datum{font-size:15px;fill:#091520;font-weight:800}.analysis{display:flex;flex-direction:column;gap:10px}
.choice{margin-top:2px;background:#101824;text-align:left;display:grid;grid-template-columns:30px 1fr auto;gap:10px;align-items:center;padding:9px 12px;width:100%}
.choice[aria-pressed=true]{background:#203043;color:white;border:1px solid #7389a6;font-weight:500}
.marker{display:grid;width:26px;height:26px;border-radius:50%;place-items:center;color:#0b1623;font-size:13px;font-weight:800}
.choice em{display:block;font-size:13px;color:#a7bacc;font-style:normal}.stat{margin-top:2px;color:#d8e6f4;font-size:14px}
#detail{margin-top:12px}.scroll{overflow:auto}table{border-collapse:collapse;width:100%;font-size:14px;white-space:nowrap;margin-top:8px}td,th{text-align:right;border-bottom:1px solid #2b394d;padding:9px 12px}
th{font-weight:500;font-size:13px;color:#aebdd0}td:first-child,th:first-child{text-align:left;padding-left:0}tbody tr[data-sel=true]{color:#6df4d4;font-weight:600}
.note{font-size:13px;margin:10px 0 0}.foot{justify-content:space-between;margin-top:18px;font-size:13px}.foot p{max-width:830px}.foot button{color:#70e4cf}.intro{margin-top:8px}
@media(max-width:865px){.full{grid-template-columns:1fr}.bar p{margin-left:0}main{padding:0 16px 28px}.kpi{gap:6px}article,section{padding:13px}article strong{font-size:21px}}
@media(max-width:600px){.kpi{grid-template-columns:1fr}article{display:grid;grid-template-columns:1fr auto;align-items:center}article p{grid-column:1/-1}.switch{display:grid;grid-template-columns:1fr 1fr;width:100%}.bar{margin-top:16px}header{padding:15px 0}header span{font-size:12px}#plot text{font-size:17px}#plot .datum{font-size:17px}h2{font-size:17px}}
</style>
<main>
<header><svg viewBox="0 0 50 29" aria-hidden="true"><path fill="#ff4354" d="M0 24 12 5H49L43 12H17L9 24ZM14 24 21 15H39L33 21H25L22 24Z"/></svg><b>Formula<i>Lab</i></b><span>FS01 EV &nbsp; / &nbsp; V6</span></header>
<div class="kicker">Hockenheim F &nbsp; · &nbsp; #01 Aksa &nbsp; · &nbsp; 2 lap</div>
<h1>Waktu finis dan konsumsi energi</h1>
<p class="intro">Bandingkan tiga strategi untuk mobil yang sama di antara delapan peserta. Pilih kondisi start dan lintasan.</p>
<div class="bar"><div class="switch" id="options"></div><p id="conditions"></p></div>
<div class="kpi" id="summary"></div>
<div class="full">
<section><h2>Hasil tiap strategi</h2><p class="note">Makin ke kiri makin cepat. Makin ke bawah makin hemat.</p>
<svg id="plot" viewBox="0 0 560 292" role="img" aria-label="Waktu finis terhadap energi bersih"></svg>
</section>
<section class="analysis"><h2>Selisih terhadap A* + MPC</h2><div id="modes"></div><p class="stat" id="delta" aria-live="polite"></p><p class="note" id="audit"></p></section>
</div>
<section id="detail"><h2>Performa dan jarak antarmobil</h2>
<div class="scroll"><table><thead><tr><th>Strategi</th><th>Finis</th><th>Waktu (s)</th><th>Energi (Wh)</th><th>Salipan¹</th><th>Pit²</th><th>Jarak SAT (m)</th><th>Kontak</th><th>Uji</th></tr></thead><tbody id="rows"></tbody></table></div>
<p class="note">¹ Perubahan urutan saat kedua mobil di lintasan. &nbsp; ² Perubahan urutan yang melibatkan pit. Jarak SAT merupakan jarak proyeksi minimum seluruh peserta.</p></section>
<div class="foot"><p id="scope">Hasil simulasi numerik. Tiap kombinasi dijalankan satu kali. Profil ban dan kondisi jalan memakai asumsi studi. Efek lalu lintas dapat mengubah hasil.</p><button id="save">Unduh 12 sesi ↓</button></div>
</main>
<script>
const data=__MATRIX__,csvText=__CSV__,el=id=>document.getElementById(id);
const keys=['base','reverse','wet','cold'],names=['Standar','Grid terbalik','Zona basah','Ban dingin'];
const labels=['A* + MPC','Reaktif + MPC','A* tanpa MPC'],colors=['#63e7cb','#f5be5d','#96bafa'];
const fmt=(v,d=2)=>Number(v).toLocaleString('id-ID',{minimumFractionDigits:d,maximumFractionDigits:d});
let cond=0,mode=1;
function draw(){
 const arr=data.filter(r=>r.condition===keys[cond]),b=arr[0],q=arr[mode];
 el('conditions').textContent='Start P'+b.grid+'  ·  Ban '+b.tyre_C+' °C  ·  '+(b.wet?'Basah lokal':'Kering');
 Array.from(el('options').children).forEach((e,i)=>e.setAttribute('aria-pressed',i===cond));
 const fast=arr.reduce((a,r)=>r.finish_s<a.finish_s?r:a),green=arr.reduce((a,r)=>r.Wh<a.Wh?r:a);
 const title=r=>labels[arr.indexOf(r)];
 el('summary').innerHTML=[['Waktu tercepat',fmt(fast.finish_s)+' s',title(fast)],['Energi terendah',fmt(green.Wh,1)+' Wh',title(green)],['Pemeriksaan sesi',arr.filter(r=>r.passed).length+' / 3',arr.reduce((n,r)=>n+r.contacts,0)+' sampel kontak']].map(v=>'<article><small>'+v[0]+'</small><strong>'+v[1]+'</strong><p>'+v[2]+'</p></article>').join('');
 let tx=arr.map(r=>r.finish_s),en=arr.map(r=>r.Wh);
 const t0=Math.floor((Math.min(...tx)-3)/5)*5,t1=Math.ceil((Math.max(...tx)+3)/5)*5,
 w0=Math.floor((Math.min(...en)-20)/25)*25,w1=Math.ceil((Math.max(...en)+20)/25)*25;
 const X=t=>78+(t-t0)/(t1-t0)*450,Y=w=>240-(w-w0)/(w1-w0)*194;
 let svg='<text x="15" y="24">Energi (Wh)</text><text x="527" y="289" text-anchor="end">Waktu (s)</text>';
 for(let j=0;j<=4;j++){
  let w=w0+(w1-w0)*j/4,t=t0+(t1-t0)*j/4;
  svg+='<path d="M78 '+Y(w)+'H528 M'+X(t)+' 46V240" stroke="#2c3d52" fill="none"/><text text-anchor="end" x="66" y="'+(Y(w)+5)+'">'+fmt(w,0)+'</text><text x="'+X(t)+'" y="263" text-anchor="middle">'+fmt(t,t%1?1:0)+'</text>';
 }
 const letter=i=>'ABC'[i],pts=arr.map(r=>[X(r.finish_s),Y(r.Wh)]);
 arr.forEach((r,i)=>{
  let [x,y]=pts[i],v=y;
  if(i<2&&Math.hypot(x-pts[1-i][0],y-pts[1-i][1])<36)v=y+(i?22:-22);
  svg+='<g transform="translate('+x+','+v+')"><title>'+labels[i]+' · '+fmt(r.finish_s)+' s · '+fmt(r.Wh)+' Wh</title>';
  if(v!==y)svg+='<path d="M0 0V'+(y-v)+'" stroke="'+colors[i]+'"/><circle cy="'+(y-v)+'" r="3" fill="'+colors[i]+'"/>';
  svg+='<circle r="14" fill="'+colors[i]+'" stroke="'+(mode===i?'#fff':'#172435')+'" stroke-width="2"/><text text-anchor="middle" y="5" class="datum">'+letter(i)+'</text></g>';
 });
 el('plot').innerHTML=svg;
 el('modes').innerHTML=arr.map((r,i)=>'<button class="choice" aria-pressed="'+(mode===i)+'"><span class="marker" style="background:'+colors[i]+'">'+letter(i)+'</span><span>'+labels[i]+'<em>'+fmt(r.finish_s,2)+' s &nbsp; · &nbsp; '+fmt(r.Wh,1)+' Wh</em></span><strong>P'+r.rank+'</strong></button>').join('');
 Array.from(el('modes').children).forEach((e,i)=>e.onclick=()=>{mode=i;draw();el('modes').children[i].focus({preventScroll:true})});
 const dt=q.finish_s-b.finish_s,de=q.Wh-b.Wh;
 el('delta').textContent=mode===0?'A* menentukan koridor. MPC memilih percepatan dengan memperhitungkan batas kecepatan di depan.':labels[mode]+' finis '+fmt(Math.abs(dt))+' detik '+(dt<0?'lebih cepat':'lebih lambat')+' dengan energi '+fmt(Math.abs(de))+' Wh '+(de<0?'lebih rendah.':'lebih tinggi.');
 el('audit').textContent=q.plans?fmt(q.audited,0)+' pencarian diaudit dengan Dijkstra. '+q.fallbacks+' kali mobil mengikuti trafik karena tidak ada rute layak.':'Jalur dipilih secara reaktif berdasarkan jarak ke kendaraan lain.';
 el('rows').innerHTML=arr.map((r,i)=>'<tr data-sel="'+(i===mode)+'">'+[labels[i],'P'+r.rank,fmt(r.finish_s,3),fmt(r.Wh),r.track_passes,r.pit_passes,fmt(r.sat_m,3),r.contacts,r.passed?'Lulus':'Periksa'].map(x=>'<td>'+x+'</td>').join('')+'</tr>').join('');
}
names.forEach((name,i)=>{const btn=document.createElement('button');btn.textContent=name;btn.onclick=()=>{cond=i;draw()};el('options').append(btn)});
el('save').onclick=()=>{let a=document.createElement('a');a.href=URL.createObjectURL(new Blob([csvText],{type:'text/csv'}));a.download='matrix.csv';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),3000)};draw();
</script></html>
