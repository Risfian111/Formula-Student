<!doctype html><html lang="id"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>FS01 · Baterai dan telemetri</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#090f17;color:#ecf3fd;font:15px system-ui;line-height:1.55}main{max-width:1140px;margin:auto;padding:25px}nav{display:flex;gap:12px;align-items:center;border-bottom:1px solid #334151;padding:0 0 16px;color:#94aabb;font-weight:600}nav b{font-weight:900;letter-spacing:-.5px;font-size:20px;color:white}nav i{color:#ff4657}h1{letter-spacing:-1.3px;font-size:clamp(28px,4vw,42px);margin:26px 0 0}h2{font-size:19px;margin:0 0 8px}p,footer,small{color:#9faec4}small{font-weight:500}p{margin:4px 0 18px}section{display:grid;grid-template-columns:repeat(4,1fr);gap:12px}article,.chart{background:#121c29;border:1px solid #283544;border-radius:12px;padding:17px 20px}strong{display:block;font-variant-numeric:tabular-nums;font-size:26px;color:#68e4c8}canvas{display:block;width:100%;height:285px;touch-action:pan-y}.chart{margin:16px 0}select{background:#1b2939;color:white;border:1px solid #394960;border-radius:6px;padding:9px 15px;font:inherit}header{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap}output{color:#bed5ed;font-size:14px;font-variant-numeric:tabular-nums}table{border-collapse:collapse;width:100%;text-align:right;font-variant-numeric:tabular-nums}td,th{padding:9px;border-bottom:1px solid #263343;white-space:nowrap}th:first-child,td:first-child{text-align:left}th{font-weight:600;color:#88a0b4;font-size:13px}td:nth-child(4){color:#68e4c8}footer{margin:20px 0;font-size:13px}@media(max-width:700px){main{padding:14px}section{grid-template-columns:1fr 1fr}article,.chart{padding:12px}strong{font-size:20px}nav{font-size:12px}canvas{height:214px}}
</style>
<main><nav><b>Formula<i>Lab</i></b> / FS01 &nbsp;·&nbsp; V6</nav><h1>Baterai dan telemetri</h1><p id="filename"></p><section id="cards"></section>
<div class="chart"><header><select aria-label="Kanal pengukuran" id="channel"></select><output id="readout"></output></header><canvas id="plot"></canvas><small id="legend"></small></div>
<div class="chart" id="compare"><h2>Galat terhadap referensi</h2><p>Perbandingan memakai sampel yang sama sebelum dan sesudah koreksi waktu.</p><div style="overflow:auto"><table><thead><tr><th>Kanal</th><th>Sampel</th><th>RMSE awal</th><th>RMSE terkoreksi</th><th>Bias</th><th>Puncak mutlak</th></tr></thead><tbody id="rows"></tbody></table></div></div>
<div class="chart"><h2>Kualitas rekaman</h2><p id="timing"></p><p id="energy"></p></div><footer id="note"></footer></main>
<script>
const [s,a]=DATA_HERE;
const get=x=>document.getElementById(x),n=(v,k=2)=>v==null?'–':v.toLocaleString('id-ID',{maximumFractionDigits:k});
get('filename').textContent=s.source+'   ·   #'+s.vehicle+'   ·   '+n(s.valid)+' dari '+n(s.frames)+' sampel valid';
for(let [k,v] of [['SOC akhir · EKF',n(100*s.soc_end,3)+' %'],['Energi bersih',n(s.energy_Wh)+' Wh'],['Konsumsi',n(s.Wh_km)+' Wh/km'],['Tunda median',n(s.delay_ms)+' ms']]){
 let b=document.createElement('article');b.append(k);let q=document.createElement('strong');q.textContent=v;b.append(q);get('cards').append(b)}
const labels={pack_V:'Tegangan (V)',soc:'SOC (fraksi)',pack_A:'Arus (A)',pack_C:'Suhu pack (°C)',speed_kmh:'Kecepatan (km/jam)',yaw_rate_dps:'Laju belok (°/s)',motor_C:'Suhu motor (°C)',innovation_V:'Residu tegangan (V)',net_Wh:'Energi bersih (Wh)',soc_ekf:'Estimasi SOC (fraksi)'};
const sel=get('channel'),c=get('plot'),ctx=c.getContext('2d');
for(let [k,v] of Object.entries(labels))if(a.some(r=>r[k]!=null))sel.add(new Option(v,k));
const twin={pack_V:'pack_pred_V',soc:'soc_ekf',pack_C:'thermal_C'};
let at=1;
function draw(){
const {width:w,height:h}=c.getBoundingClientRect(),r=Math.min(2,devicePixelRatio||1);
c.width=w*r;c.height=h*r;ctx.scale(r,r);ctx.font='11px system-ui';
const k=sel.value,keys=twin[k]?[k,twin[k]]:[k],v=a.flatMap(b=>keys.map(q=>b[q])).filter(Number.isFinite);
const lo=Math.min(...v),hi=Math.max(...v),y=v=>h-32-(h-56)*(v-lo)/(hi-lo||1),x=t=>64+(w-80)*(t-a[0].source_s)/(a.at(-1).source_s-a[0].source_s);
ctx.fillStyle='#a6b9cd';for(let j=0;j<5;j++){let val=lo+(hi-lo)*j/4;ctx.fillText(n(val,4),0,y(val)+3);ctx.fillStyle='#2b394b';ctx.fillRect(64,y(val),w-80,1);ctx.fillStyle='#a6b9cd'}
for(let i=0;i<=4;i++){let t=a[0].source_s+(a.at(-1).source_s-a[0].source_s)*i/4;ctx.fillText(n(t,1)+' s',x(t)-14,h-6)}
keys.forEach((key,i)=>{ctx.beginPath();ctx.strokeStyle=['#5ee4c9','#f6bc5e'][i];ctx.lineWidth=1.65;let prev=null;for(let b of a){if(b[key]==null){prev=null;continue}if(prev===null||b.break_before)ctx.moveTo(x(b.source_s),y(b[key]));else ctx.lineTo(x(b.source_s),y(b[key]));prev=b.source_s}ctx.stroke()});
let t=a[0].source_s+at*(a.at(-1).source_s-a[0].source_s),b=a.reduce((p,q)=>Math.abs(p.source_s-t)<Math.abs(q.source_s-t)?p:q);
ctx.fillStyle='#c7deed88';ctx.fillRect(x(b.source_s),12,1,h-42);get('readout').textContent=n(b.source_s,3)+' s   /   '+keys.map(key=>n(b[key],5)).join('  ·  ');
get('legend').textContent='Hijau menunjukkan data kanal terpilih.'+(keys.length>1?' Kuning menunjukkan estimasi model.':'')+' Geser penunjuk pada grafik untuk membaca nilai.'}
sel.onchange=draw;window.onresize=draw;c.onpointermove=e=>{at=Math.min(1,Math.max(0,(e.offsetX-64)/(c.clientWidth-80)));draw()};draw();
get('compare').hidden=!Object.keys(s.metrics).length;
for(let [k,v] of Object.entries(s.metrics)){let tr=get('rows').insertRow();for(let value of [labels[k]||k,v.n,v.raw_rmse,v.aligned_rmse,v.bias,v.max_abs])tr.insertCell().textContent=typeof value==='number'?n(value,5):value}
const q=s.quality,e=s.matched_energy;
get('timing').textContent=s.mode+'  ·  Tunda P95 '+n(q.p95_delay_ms,2)+' ms  ·  Jeda terpanjang '+n(q.largest_gap_s,3)+' s  ·  '+q.gaps_over_250ms+' jeda di atas 250 ms  ·  Selisih waktu frame CAN maksimum '+n(q.max_can_skew_ms,2)+' ms';
get('energy').textContent=e&&e.delta_Wh_km!=null?'Interval bersama '+n(e.common_s,2)+' s  ·  Data '+n(e.input_Wh_km)+' Wh/km  ·  Acuan '+n(e.reference_Wh_km)+' Wh/km  ·  Selisih '+n(e.delta_Wh_km)+' Wh/km':'Perbandingan energi memerlukan acuan dan kecepatan pada interval yang sama.';
get('note').textContent='Sampel tidak terpakai '+(s.frames-s.valid)+'   ·   Jeda yang dilewati '+n(s.excluded_s,3)+' s   ·   Inovasi ditolak '+s.voltage_outliers+'. Estimasi hanya untuk analisis. Data contoh berasal dari simulasi. Akurasi pada mobil fisik belum diuji.'
</script></html>
