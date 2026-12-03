# Builds report.html from data.csv and opens it.
param([string]$DataDir = $PSScriptRoot, [switch]$NoOpen)
$csv = Join-Path $DataDir 'data.csv'
if (-not (Test-Path $csv)) { Write-Host 'No data yet - run monitor.ps1 first.'; return }
$json = Import-Csv $csv | ConvertTo-Json -Compress
if ($json -notmatch '^\[') { $json = "[$json]" }
$out = Join-Path $DataDir 'report.html'
$html = @'
<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Wifi ProMax Tuner Report</title>
<script src="https://cdnjs.cloudflare.com/ajax/libs/Chart.js/4.4.1/chart.umd.min.js"></script>
<style>
:root{--bg:#f7f7f5;--card:#fff;--fg:#1d1d1f;--mut:#6b6b6b;--bd:#e4e4e0;--good:#2e7d4f;--bad:#c0392b;--warn:#b7791f}
@media (prefers-color-scheme:dark){:root{--bg:#141414;--card:#1e1e1e;--fg:#eee;--mut:#9a9a9a;--bd:#2c2c2c}}
body{margin:0;background:var(--bg);color:var(--fg);font:15px/1.5 system-ui,Segoe UI,sans-serif}
main{max-width:1100px;margin:0 auto;padding:24px 16px}
h1{font-size:22px;margin:0 0 4px}.sub{color:var(--mut);margin:0 0 20px}
.tiles{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:12px;margin-bottom:20px}
.tile,.card{background:var(--card);border:1px solid var(--bd);border-radius:10px;padding:14px}
.tile b{display:block;font-size:24px}.tile span{color:var(--mut);font-size:13px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,480px),1fr));gap:12px}
.card h2{font-size:15px;margin:0 0 8px}ul{margin:0;padding-left:18px}li{margin:4px 0}
.good{color:var(--good)}.bad{color:var(--bad)}.warn{color:var(--warn)}
</style></head><body><main>
<h1>Wifi ProMax Tuner</h1><p class="sub" id="sub"></p>
<div class="tiles" id="tiles"></div>
<div class="card" style="margin-bottom:12px"><h2>Diagnosis</h2><ul id="dx"></ul></div>
<div class="grid">
<div class="card"><h2>Download speed over time (Mbps)</h2><canvas id="c1"></canvas></div>
<div class="card"><h2>Ping: router (Wi-Fi) vs internet (4G), ms</h2><canvas id="c2"></canvas></div>
<div class="card"><h2>Average speed by hour of day</h2><canvas id="c3"></canvas></div>
<div class="card"><h2>Average internet ping by hour of day</h2><canvas id="c4"></canvas></div>
</div></main>
<script>
const D=__DATA__.map(r=>{const o={...r};for(const k in o){if(k!=='time'&&k!=='ssid'&&k!=='band'&&o[k]!==''&&!isNaN(o[k]))o[k]=+o[k]}return o});
const num=a=>a.filter(v=>typeof v==='number');const avg=a=>{a=num(a);return a.length?a.reduce((x,y)=>x+y,0)/a.length:null};
const med=a=>{a=num(a).sort((x,y)=>x-y);return a.length?a[Math.floor(a.length/2)]:null};const f=(v,d=1)=>v==null?'–':v.toFixed(d);
document.getElementById('sub').textContent=`${D.length} samples · ${D[0].time} → ${D[D.length-1].time}`;
const dl=D.map(r=>r.download_mbps),np=D.map(r=>r.net_ping),rp=D.map(r=>r.router_ping);
const tiles=[['Median download',f(med(dl))+' Mbps'],['Best download',f(Math.max(...num(dl)))+' Mbps'],['Median internet ping',f(med(np),0)+' ms'],['Median router ping',f(med(rp),0)+' ms'],['Avg packet loss (4G)',f(avg(D.map(r=>r.net_loss)),0)+' %'],['Avg DNS lookup',f(avg(D.map(r=>r.dns_ms)),0)+' ms']];
document.getElementById('tiles').innerHTML=tiles.map(t=>`<div class="tile"><span>${t[0]}</span><b>${t[1]}</b></div>`).join('');
const hours=[...Array(24).keys()],by=k=>hours.map(h=>avg(D.filter(r=>+r.time.slice(11,13)===h).map(r=>r[k])));
const hDl=by('download_mbps'),hNp=by('net_ping');
const dx=[];const mr=med(rp),mn=med(np),md=med(dl);
if(mr!=null&&mr>30)dx.push(['bad','Wi-Fi between PC and router is slow/jittery (router ping '+f(mr,0)+' ms). Change Wi-Fi channel or move closer.']);
else if(mr!=null)dx.push(['good','Wi-Fi between PC and router is healthy (router ping '+f(mr,0)+' ms).']);
if(mn!=null&&mn>100)dx.push(['bad','4G link is the bottleneck: internet ping '+f(mn,0)+' ms. Check router position / signal (RSRP, SINR) / band.']);
if(md!=null&&md<10)dx.push(['warn','Median speed '+f(md)+' Mbps is low for 4G.']);
const valid=hours.filter(h=>hDl[h]!=null);
if(valid.length>=4){const best=valid.reduce((a,b)=>hDl[a]>hDl[b]?a:b),worst=valid.reduce((a,b)=>hDl[a]<hDl[b]?a:b);
dx.push(['', `Fastest hour: ${best}:00 (${f(hDl[best])} Mbps). Slowest hour: ${worst}:00 (${f(hDl[worst])} Mbps).`]);
if(hDl[best]>2*hDl[worst])dx.push(['warn','Speed more than doubles off-peak → the network is congested at busy times. Schedule big downloads for '+best+':00.']);}
else dx.push(['','Need samples across more hours of the day to find patterns — keep the monitor running a few days.']);
const busy=D.filter(r=>r.house_dl_mbps>1);if(busy.length)dx.push(['warn',`${busy.length} samples had other devices already using >1 Mbps when the test ran — they compete for the same 4G link.`]);
document.getElementById('dx').innerHTML=dx.map(d=>`<li class="${d[0]}">${d[1]}</li>`).join('');
const css=getComputedStyle(document.documentElement),fg=css.getPropertyValue('--mut').trim(),grid=css.getPropertyValue('--bd').trim();
Chart.defaults.color=fg;Chart.defaults.borderColor=grid;const lab=D.map(r=>r.time.slice(5,16));
const o={responsive:true,interaction:{mode:'index',intersect:false},plugins:{legend:{position:'bottom'}}};
new Chart(c1,{type:'line',data:{labels:lab,datasets:[{label:'Download',data:dl,borderColor:'#2f6fd6',tension:.3,pointRadius:2}]},options:o});
new Chart(c2,{type:'line',data:{labels:lab,datasets:[{label:'Router (Wi-Fi)',data:rp,borderColor:'#2e9e6a',pointRadius:2},{label:'Internet (4G)',data:np,borderColor:'#d65a2f',pointRadius:2}]},options:o});
new Chart(c3,{type:'bar',data:{labels:hours.map(h=>h+':00'),datasets:[{label:'Mbps',data:hDl,backgroundColor:'#2f6fd6'}]},options:o});
new Chart(c4,{type:'bar',data:{labels:hours.map(h=>h+':00'),datasets:[{label:'ms',data:hNp,backgroundColor:'#d65a2f'}]},options:o});
</script></body></html>
'@
$html.Replace('__DATA__', $json) | Set-Content $out -Encoding utf8
Write-Host "Report: $out"
if (-not $NoOpen) { Start-Process $out }
