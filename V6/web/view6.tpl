<!doctype html>
<html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>FormulaLab · Hockenheim | V6</title>
<style>
:root{color-scheme:dark;--navy:#090f1b;--dash:#101927;--ink:#f5f7fd;--grey:#a6b5c9;--edge:#263145;--a:#61f4cf;--r:#ff3f54}
*{box-sizing:border-box}body{margin:0;background:var(--navy);color:var(--ink);font:14px "Segoe UI",Arial,sans-serif;font-variant-numeric:tabular-nums}button,select{cursor:pointer;color:inherit;background:#1d2839;border:1px solid #394558;border-radius:6px;padding:9px 13px;font-weight:650;font:inherit;height:39px}button:hover,select:hover{background:#30405a}button:focus-visible,select:focus-visible,input:focus-visible{outline:2px solid var(--a)}.on{background:#123d3a;color:var(--a);border-color:#368378}header,.row,.grow,.top,.actions,.foot{display:flex;align-items:center;gap:12px}.grow{flex:1}header{padding:12px 2.2%;border-bottom:1px solid #303849;background:#0a101b}header h1{font-size:22px;letter-spacing:-1px;margin:0;font-weight:900;font-style:italic}h1 em{color:var(--r)}.top{border-left:1px solid #485063;padding-left:18px;margin-left:6px;font-weight:650}small,.cap{display:block;font-weight:700;line-height:1.4;font-size:10px;color:var(--grey);letter-spacing:1.3px;text-transform:uppercase}.cap{color:var(--a)}.stage{position:relative;overflow:hidden;height:clamp(402px,calc(100dvh - 253px),960px);min-height:370px;background:#182737}.stage canvas{position:absolute;width:100%;height:100%;top:0;left:0;display:block}.stage #hud{pointer-events:none}.plate{background:#0a1220eb;border:1px solid #99c9ee25;box-shadow:0 8px 40px #040c1730;border-radius:9px}.tower{position:absolute;top:19px;left:1.6%;width:177px;overflow:hidden}.tower h3{font:700 11px "Segoe UI",Arial;margin:0;padding:11px 9px;letter-spacing:1.1px;border-bottom:2px solid var(--r)}.tower h3 span{float:right;color:#aabed2;font-weight:500}.car{display:grid;grid-template-columns:15px 4px 1fr auto;gap:7px;align-items:center;width:100%;text-align:left;border:0;border-radius:0;border-bottom:1px solid #ffffff0f;font-size:12px;padding:0 9px;height:32px;background:transparent}.car.active{background:#dffef5;color:#061618}.car b{border-radius:2px;color:#eff5fa;font-size:12px}.car.active b{color:#0b1630}.car i{width:4px;height:18px;background:var(--l);border-radius:2px}.car strong{white-space:nowrap;font-weight:650}.car span{font:11px Consolas,monospace;text-align:right}.passport{position:absolute;bottom:17px;left:1.6%;display:flex;align-items:stretch;overflow:hidden}.num{font-size:30px;font-weight:900;font-style:italic;background:var(--lc);border-left:5px solid var(--ac);padding:11px 13px;line-height:1}.id{padding:8px 14px;min-width:129px}.id b{font-size:16px}.id small{letter-spacing:.6px;font-size:10px}.time{position:absolute;right:1.6%;top:19px;padding:10px 15px;font-size:20px;font-weight:bold;line-height:1.35;text-align:right;min-width:138px}.time .cap{font-size:9px}.track{position:absolute;right:1.6%;bottom:17px;width:152px;height:176px;padding:6px;pointer-events:none}#map{position:static;width:100%;height:100%}.status{position:absolute;top:19px;left:50%;transform:translateX(-50%);text-align:center;max-width:38%;padding:10px 16px;font-size:13px}.status:empty,[hidden]{display:none!important}.loading{position:absolute;inset:0;display:grid;place-items:center;background:#0b1626;color:var(--a);padding:25px}.controls{padding:14px 2.2% 15px;background:#101926}.actions{margin-top:10px}.actions button,.actions select{font-weight:600;font-size:13px}.play{background:var(--a);color:#09241e;font-weight:800;min-width:98px;border-color:transparent}.play:hover{background:#8dfce0}.seekbox{position:relative;flex:1;height:20px}.seekbox input{position:absolute;margin:0;width:100%;height:20px;cursor:pointer;accent-color:var(--a)}.ticks{position:absolute;left:8px;right:8px;bottom:-2px;pointer-events:none}.ticks i{position:absolute;height:4px;width:2px;background:#fc6876}output{font:600 13px Consolas,monospace}.metrics{display:grid;grid-template-columns:1.1fr repeat(6,1fr);gap:10px;border-top:1px solid #283348;padding:13px 2.2%;background:#0b1220}.metrics div{padding-left:15px;border-left:1px solid var(--edge)}.metrics div:first-child{border:0;padding-left:0}.metrics b{display:inline-block;margin:3px 0 0;font-size:24px;letter-spacing:-.7px;font-weight:700}.metrics small{font-size:10px}.metrics span{color:#a5b2c6;font-size:12px;margin-left:5px}meter{display:block;margin:2px 0 0;width:80%;height:6px;appearance:none;border:0;background:#32415a;border-radius:5px}meter::-webkit-meter-bar{border:0;background:#32415a}meter::-webkit-meter-optimum-value{background:var(--a)}#brake::-webkit-meter-optimum-value{background:var(--r)}.foot{justify-content:space-between;margin:0 2.2%;padding:12px 0;font-size:11px;color:#adbed1;line-height:1.6;border-top:1px solid #233143}#planStat{font-weight:600;color:var(--a)}body.wide .stage{height:calc(100dvh - 124px)}body.wide .metrics,body.wide .foot{display:none}body.wide .controls{padding:5px 2% 8px}body.wide header{display:none}body.wide .stage{height:calc(100dvh - 82px)}
@media(max-width:940px){.top{display:none}header{gap:7px}.actions{gap:6px;flex-wrap:wrap}.stage{height:56vh}.actions button,.actions select,header button{padding:7px 9px}.metrics{grid-template-columns:repeat(4,1fr)}.metrics div:nth-child(5){border-left:none;padding:0}.foot{flex-wrap:wrap;gap:4px}.foot span:last-child{display:none}.time{font-size:16px}.tower{width:147px}.car{padding:0 5px;gap:5px}.track{width:112px;height:136px}.metrics b{font-size:20px}}
@media(max-width:640px){header h1{font-size:18px}header{flex-wrap:wrap}.stage{height:58vh;min-height:402px}header select{font-size:12px;max-width:106px}header button{font-size:11px}.tower{top:8px;width:61px}.car{grid-template-columns:12px 4px auto;font-size:11px;height:25px}.car span,.car strong span,.tower h3 span{display:none}.tower h3{font-size:9px;padding:7px 4px}.num{font-size:19px;padding:8px}.id{min-width:0;padding:4px 8px}.id b{font-size:12px}.id small{font-size:8px}.track{width:86px;height:107px;bottom:7px}.passport{bottom:7px}.time{min-width:0;font-size:12px;top:8px;padding:6px}.status{top:66px;font-size:10px;max-width:48%;padding:5px 8px}.actions .grow{display:none}.actions button,.actions select{padding:6px;font-size:11px;height:32px}.play{min-width:66px}.metrics{gap:9px;grid-template-columns:repeat(3,1fr)}.metrics div{padding-left:6px;border:0}.metrics small{font-size:8px}.metrics b{font-size:17px}.metrics span{font-size:10px}.metrics div:last-child{display:none}body.wide .stage{height:calc(100dvh - 132px)}.controls{padding:10px 2%}output{font-size:11px}.row{gap:6px}header .grow{display:none}header select{margin-left:auto}}
:root{--r:#ff304f;--a:#66f2d4}body{background:#0b121e}
.engineer{margin:0 1.7% 20px;padding:17px 0 0;border-top:1px solid #33435a}
.engineer h2{font-size:16px;line-height:1.2;margin:0 0 15px;font-style:italic}
.engineer h2 i{color:var(--a);font-size:10px;letter-spacing:1.2px;margin-right:12px;text-transform:uppercase}
.dataWrap{overflow-x:auto;border-radius:6px}
table{font-variant-numeric:tabular-nums;font-size:13px;border-spacing:0;width:100%;white-space:nowrap;min-width:860px;background:#121d2e}
td,th{padding:10px 9px;text-align:right;border-bottom:1px solid #263044}
td:nth-child(2),th:nth-child(2){text-align:left}
td:nth-child(2){font-weight:650}
tbody tr{cursor:pointer}
thead{font-size:10px;color:#bac8dc;text-transform:uppercase;letter-spacing:.55px;background:#1b283b}
tr.sel{background:#164545;color:#c8fff3}tbody tr:hover{background:#294858}
.three{margin-top:12px;display:grid;grid-template-columns:repeat(3,minmax(182px,1fr));gap:14px}
.three article{background:#121d2e;border:1px solid #27364b;border-radius:6px;padding:16px}
.three p{font-size:13px;line-height:1.5;color:#c4d4ea;margin:7px 0 2px}
.three .dyn{font-size:20px;color:var(--a);margin:7px 0 12px;font-weight:730}
.three canvas{width:100%;height:66px}
#pulse{display:grid;grid-template-columns:1fr 1fr;gap:6px 14px;margin-top:13px}
#pulse>span{display:block;padding:9px;border-left:5px solid #68f1d4;background:#1c293a;color:#e6f2ff;font-size:13px;font-variant-numeric:tabular-nums}
#jumpPit{border-color:#f5bc44;color:#fbe0a0}
#dataButton{border-color:#536c80;color:#97fff0}
#back{float:right;height:30px;padding:4px 10px;font-size:12px}
#modeFlag{font-size:10px;text-transform:uppercase;letter-spacing:1.2px;color:#aabed5;margin-top:3px}
.pitHUD{position:absolute;right:1.6%;top:98px;display:flex;flex-direction:column;align-items:end;color:#eaf3ff;padding:9px 12px;font-size:12px;gap:5px}
.pitHUD strong{font-size:13px;font-weight:750;color:#ffdf84}
.pitHUD b{font-size:13px;letter-spacing:.3px;color:#68f9d8}#ticks i.pitTick{background:#ffce52;height:11px}
.wide .engineer{display:none}
#source{font-size:10px;color:#a7bbd6}
footer{letter-spacing:.3px;padding:0 2% 22px;color:#a7bbd6;font-size:12px}
.actions button{padding:8px 12px}
@media(max-width:1120px){.actions{gap:6px;flex-wrap:wrap}.actions button{font-size:12px;padding:7px}.top{display:none}}
@media(max-width:900px){.three{grid-template-columns:1fr}.actions button{flex-grow:1}.actions .grow{display:none}.pitHUD{font-size:11px}.pitHUD strong,.pitHUD b{font-size:11px}}
@media(max-width:640px){.pitHUD{top:73px;gap:2px;padding:5px}.pitHUD span{display:none}header{padding:9px;gap:6px}header h1{font-size:17px}header svg{width:27px}#dataButton{font-size:11px}.engineer{padding:15px 4px}td,th{padding:9px 7px}.status{top:65%;font-size:11px}.engineer h2 i{display:block;margin:4px 0}.car strong span{display:none}#wide{display:none}.foot{flex-wrap:wrap}.stage{min-height:374px}}
 .v6head{display:flex;align-items:center;justify-content:space-between;gap:10px}.v6head strong{display:block;font-size:18px;margin:7px 0}.v6head small,#sourceDetails{color:#a5b4ca;line-height:1.5;font-size:13px}#sourceDetails{margin:10px 0 18px}.wheelData{display:grid;grid-template-columns:repeat(4,1fr);gap:8px}.wheelData[hidden]{display:none}.wheelData div{background:#172333;border:1px solid #273543;padding:12px 14px;border-radius:7px;font-weight:600;font-size:16px;line-height:1.6}.wheelData small{display:block;font-size:12px;color:#b3c1d1;font-weight:400}.wheelData b{color:#62eac9;margin-right:8px}
@media(max-width:760px){.wheelData{grid-template-columns:1fr 1fr}.wheelData div{padding:10px;font-size:14px}.actions{flex-wrap:wrap}.v6head strong{font-size:15px}}
</style></head><body>
<header><svg viewBox="0 0 50 29" width="39" aria-hidden="true"><path fill="#f6344b" d="M0 24 12 5H49L43 12H17L9 24ZM14 24 21 15H39L33 21H25L22 24Z"/></svg><h1>Formula<em>Lab</em></h1>
<div class="top"><div>Hockenheim F<small id="modeFlag">V6 &nbsp; / &nbsp; Formula Student EV</small></div></div><div class="grow"></div>
<select id="cam" aria-label="Sudut kamera"><option>Grid TV</option><option>Chase</option><option>Front ¾</option><option>Cockpit</option><option>Trackside</option><option>Helikopter</option><option>Orbit</option><option>Atas</option><option>Rombongan</option><option>Pit lane</option></select>
<button id="lines" title="Ikuti mobil A* dan tampilkan prakiraan jalurnya">Jalur A*</button><button id="dataButton">Telemetri</button><button id="wide">Perbesar</button></header>
<main><div class="stage" id="stage">
<canvas id="gl"></canvas><canvas id="hud"></canvas>
<aside id="tower" class="plate tower"><h3>POSISI <span>GAP / m</span></h3><div id="ranks"></div></aside>
<div class="plate passport"><div class="num" id="no">01</div><div class="id"><b id="pilot">Aksa</b><small id="style">A* adaptif</small></div></div>
<div class="plate time"><small class="cap" id="progress">LAP 1 / 1</small><span id="timer">0:00.00</span></div>
<div class="plate pitHUD"><strong id="pitFlag"></strong><b id="tTemp"></b><span id="draft"></span></div>
<div class="plate track"><canvas id="map" width="304" height="350"></canvas></div>
<div class="status plate" id="notice"></div><div id="load" class="loading">Menyiapkan sirkuit dan delapan mobil…</div>
</div>
<div class="controls"><div class="row"><output id="t0">0:00.00</output><div class="seekbox"><input id="seek" aria-label="Waktu balapan" type="range" min="-3" max="260" value="-3" step=".01"><div id="ticks" class="ticks"></div></div><output id="t1"></output></div>
<div class="actions"><button id="play" class="play">▶ &nbsp;Putar</button><button id="start">Ulang</button><select aria-label="Kecepatan" id="rate"><option value=".25">0,25×</option><option value=".5">0,5×</option><option value="1" selected>1×</option><option value="2">2×</option><option value="4">4×</option><option value="8">8×</option></select>
<button id="pass">Salipan berikutnya</button><button id="move">Manuver A*</button><button id="jumpPit">Pit stop</button>
<div class="grow"></div><button id="shape" title="Ubah skala bodi untuk seluruh peserta">Bodi GP</button><button id="names" class="on">Nomor</button><button id="down">Unduh CSV</button></div></div>
<div class="metrics">
<div><small>Kecepatan</small><b id="v">0</b><span>km/jam</span></div><div><small>Gas</small><b id="th">0</b><span>%</span><meter id="gas"></meter></div><div><small>Rem</small><b id="br">0</b><span>%</span><meter id="brake"></meter></div>
<div><small>Torsi motor</small><b id="trq">0</b><span>Nm</span></div><div><small>Daya DC</small><b id="pow">0</b><span>kW</span></div><div><small>SOC</small><b id="soc">80</b><span>%</span></div><div><small>Posisi lateral</small><b id="lat">0</b><span>m</span></div></div>
<div class="foot"><span><span id="source"></span> · <span id="length"></span></span><span id="planStat"></span><span>Pilih mobil di klasemen · C untuk kamera · Spasi untuk putar</span></div>
<section class="engineer" id="engineer">
<div class="v6head"><div><small>FS01 / 06 &nbsp; · &nbsp; PEMERIKSAAN SESI</small><strong id="verdict"></strong></div><button id="dataDrive">Data roda</button></div>
<div id="wheelData" class="wheelData"></div><div id="sourceDetails"></div>
<button id="back">↑ Kembali ke sirkuit</button>
<h2><i>V6 / Pit wall</i> Telemetri delapan mobil</h2>
<div class="dataWrap"><table>
<thead><tr><th>Pos</th><th>Pembalap</th><th>km/h</th><th>Jarak • m</th><th>SOC • %</th><th>Daya • kW</th><th>Ban • °C</th><th>Aus • %</th><th>Drag ↓ %</th><th>DF ↓ %</th><th>Stop</th><th>Mode</th></tr></thead>
<tbody id="liveRows"></tbody></table></div>
<div class="three">
<article><small id="tyreTitle">Kondisi ban</small><div id="pulse"></div><p>FL / FR depan · RL / RR belakang. Angka per roda memperlihatkan suhu dan keausan.</p></article>
<article><small>Kecepatan · 15 detik terakhir</small><div class="dyn" id="airData"></div><canvas id="trace" width="620" height="115"></canvas><p id="motorData"></p></article>
<article><small>Strategi &amp; lalu lintas</small><div class="dyn" id="phase"></div><p id="planData"></p><p id="contactData"></p><p id="stintData"></p></article>
</div>
</section>
<footer>DF = downforce. Pengurangan drag dan downforce dibandingkan dengan udara bebas. Kolom ban dan aus menunjukkan nilai tertinggi tiap mobil. Klik baris peserta untuk berpindah kamera.</footer>
</main>
<script>
'use strict';
const info=__INFO__,track=__TRACK__,fleet=__FLEET__,plans=__PLANS__;
const encoded=[__B0__,__B1__,__B2__];
__RUNTIME__
</script></body></html>
