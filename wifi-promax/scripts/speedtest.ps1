# Quick speed test via Cloudflare: 2x download + 1 upload + 10 pings. ~10 MB of data.
param([int]$DownloadBytes = 4000000, [int]$UploadBytes = 2000000, [int]$Runs = 2)
$ErrorActionPreference = 'SilentlyContinue'
$dl = @()
foreach ($i in 1..$Runs) {
    try {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $b = (New-Object Net.WebClient).DownloadData("https://speed.cloudflare.com/__down?bytes=$DownloadBytes")
        $sw.Stop(); $dl += $b.Length * 8 / 1e6 / $sw.Elapsed.TotalSeconds
    } catch { $dl += 0 }
}
$ul = $null
try {
    $data = New-Object byte[] $UploadBytes
    $sw = [Diagnostics.Stopwatch]::StartNew()
    Invoke-WebRequest 'https://speed.cloudflare.com/__up' -Method Post -Body $data -UseBasicParsing -TimeoutSec 120 | Out-Null
    $sw.Stop(); $ul = $UploadBytes * 8 / 1e6 / $sw.Elapsed.TotalSeconds
} catch {}
$p = @((Test-Connection 1.1.1.1 -Count 10 -TimeoutSeconds 2 | Where-Object Status -eq 'Success').Latency)
"Download {0:N1} Mbps (runs: {1}) | Upload {2} Mbps | Ping avg {3:N0} ms | loss {4}/10" -f `
    ($dl | Measure-Object -Average).Average, (($dl | ForEach-Object { '{0:N1}' -f $_ }) -join ', '), `
    $(if ($ul) { '{0:N1}' -f $ul } else { 'n/a' }), ($p | Measure-Object -Average).Average, (10 - $p.Count)
