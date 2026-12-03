# Takes one network sample and appends it to data.csv.
# Separates "Wi-Fi problem" (PC->router) from "4G problem" (router->internet).
param(
    [string]$DataDir = $(if ($env:WIFITUNER_DATA) { $env:WIFITUNER_DATA } else { $PSScriptRoot }),
    [int]$DownloadBytes = 2000000,   # ~2 MB per test; ~96 MB/day if run every 30 min all day
    [string]$Router = ((Get-NetRoute -DestinationPrefix 0.0.0.0/0 | Sort-Object RouteMetric | Select-Object -First 1).NextHop)
)
$ErrorActionPreference = 'SilentlyContinue'
$csv = Join-Path $DataDir 'data.csv'

function PingStats($target, $count) {
    $r = Test-Connection $target -Count $count -TimeoutSeconds 2
    $ok = @($r | Where-Object Status -eq 'Success').Latency
    $loss = [math]::Round(100 * ($count - $ok.Count) / $count, 0)
    if ($ok.Count -eq 0) { return @{avg=$null; max=$null; jitter=$null; loss=$loss} }
    $avg = ($ok | Measure-Object -Average).Average
    $jit = 0; for ($i=1; $i -lt $ok.Count; $i++) { $jit += [math]::Abs($ok[$i]-$ok[$i-1]) }
    if ($ok.Count -gt 1) { $jit = $jit / ($ok.Count-1) }
    @{avg=[math]::Round($avg,0); max=($ok | Measure-Object -Maximum).Maximum; jitter=[math]::Round($jit,0); loss=$loss}
}

# --- Wi-Fi link (PC side)
$w = netsh wlan show interfaces
function W($k) { (($w | Select-String "^\s+$k\s+:") -replace '.*:\s*','').Trim() | Select-Object -First 1 }
$ssid = W 'SSID'; $signal = (W 'Signal') -replace '%',''; $rssi = W 'Rssi'
$channel = W 'Channel'; $band = W 'Band'; $rx = W 'Receive rate \(Mbps\)'; $tx = W 'Transmit rate \(Mbps\)'

# --- Router status (no login needed for these)
$lte = @{}
try {
    $s = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    [xml]$t = (Invoke-WebRequest "http://$Router/api/webserver/SesTokInfo" -WebSession $s -UseBasicParsing -TimeoutSec 4).Content
    $s.Cookies.Add((New-Object System.Net.Cookie('SessionID', ($t.response.SesInfo -replace 'SessionID=',''), '/', $Router)))
    $h = @{'__RequestVerificationToken' = $t.response.TokInfo}
    [xml]$st = (Invoke-WebRequest "http://$Router/api/monitoring/status" -WebSession $s -Headers $h -UseBasicParsing -TimeoutSec 4).Content
    [xml]$tr = (Invoke-WebRequest "http://$Router/api/monitoring/traffic-statistics" -WebSession $s -Headers $h -UseBasicParsing -TimeoutSec 4).Content
    $lte.bars    = $st.response.SignalIcon
    $lte.nettype = $st.response.CurrentNetworkTypeEx   # 101 = LTE
    $lte.users   = $st.response.CurrentWifiUser
    $lte.rdl     = [math]::Round([double]$tr.response.CurrentDownloadRate * 8 / 1e6, 2)  # Mbps whole house, before test
    $lte.rul     = [math]::Round([double]$tr.response.CurrentUploadRate * 8 / 1e6, 2)
} catch {}

# --- Latency: router vs internet
$gw  = PingStats $Router 10
$net = PingStats '1.1.1.1' 10

# --- DNS lookup time (random name so it isn't cached)
$dnsMs = $null
try { $dnsMs = [int](Measure-Command { Resolve-DnsName ("t$(Get-Random).cloudflare.com") -DnsOnly -ErrorAction Stop | Out-Null }).TotalMilliseconds } catch {}

# --- Download throughput
$dl = $null
try {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $b = (New-Object Net.WebClient).DownloadData("https://speed.cloudflare.com/__down?bytes=$DownloadBytes")
    $sw.Stop(); $dl = [math]::Round($b.Length * 8 / 1e6 / $sw.Elapsed.TotalSeconds, 2)
} catch {}

$row = [pscustomobject]@{
    time = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); ssid = $ssid; band = $band; channel = $channel
    wifi_signal = $signal; rssi = $rssi; link_rx = $rx; link_tx = $tx
    router_ping = $gw.avg; router_ping_max = $gw.max; router_jitter = $gw.jitter; router_loss = $gw.loss
    net_ping = $net.avg; net_ping_max = $net.max; net_jitter = $net.jitter; net_loss = $net.loss
    dns_ms = $dnsMs; download_mbps = $dl
    lte_bars = $lte.bars; lte_type = $lte.nettype; wifi_users = $lte.users
    house_dl_mbps = $lte.rdl; house_ul_mbps = $lte.rul
}
$row | Export-Csv $csv -Append
$row

