# One-shot network diagnosis. Read-only: changes nothing.
$ErrorActionPreference = 'SilentlyContinue'
function H($t) { "`n=== $t ===" }

H 'Wi-Fi link'
$w = netsh wlan show interfaces
$w | Select-String '^\s+(Name|Description|State|SSID|Band|Channel|Radio type|Authentication|Receive rate|Transmit rate|Signal|Rssi)\s+:' | ForEach-Object { $_.Line.Trim() }

H 'Gateway / DNS'
$route = Get-NetRoute -DestinationPrefix 0.0.0.0/0 | Sort-Object RouteMetric | Select-Object -First 1
$gw = $route.NextHop
$alias = (Get-NetAdapter -InterfaceIndex $route.ifIndex).Name
"Interface : $alias"
"Gateway   : $gw"
"DNS       : " + ((Get-DnsClientServerAddress -InterfaceIndex $route.ifIndex -AddressFamily IPv4).ServerAddresses -join ', ')

H 'Router identification'
try {
    $r = Invoke-WebRequest "http://$gw/" -UseBasicParsing -TimeoutSec 5 -MaximumRedirection 3
    $title = ([regex]::Match($r.Content, '<title>([^<]*)</title>', 'IgnoreCase')).Groups[1].Value
    "HTTP title : $title"
    "Server     : $($r.Headers['Server'])"
} catch { "Web UI not reachable on http://$gw/" }
# Huawei LTE (HiLink) API — works without login for a few endpoints
try {
    $s = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    [xml]$t = (Invoke-WebRequest "http://$gw/api/webserver/SesTokInfo" -WebSession $s -UseBasicParsing -TimeoutSec 4).Content
    if ($t.response.TokInfo) {
        $s.Cookies.Add((New-Object System.Net.Cookie('SessionID', ($t.response.SesInfo -replace 'SessionID=', ''), '/', $gw)))
        $h = @{ '__RequestVerificationToken' = $t.response.TokInfo }
        "Huawei HiLink API detected"
        foreach ($p in 'api/device/basic_information', 'api/net/current-plmn', 'api/monitoring/status') {
            try {
                [xml]$x = (Invoke-WebRequest "http://$gw/$p" -WebSession $s -Headers $h -UseBasicParsing -TimeoutSec 4).Content
                $x.response.ChildNodes | Where-Object { $_.Name -in 'devicename','FullName','SignalIcon','CurrentNetworkTypeEx','CurrentWifiUser','TotalWifiUser','ConnectionStatus','PrimaryDns' } |
                    ForEach-Object { "  {0,-22}: {1}" -f $_.Name, $_.InnerText }
            } catch {}
        }
        "  (CurrentNetworkTypeEx 101 = LTE/4G, 1011 = LTE+; ConnectionStatus 901 = connected)"
    }
} catch {}

H 'Latency: router (Wi-Fi) vs internet (ISP)'
foreach ($target in @($gw, '1.1.1.1', '8.8.8.8')) {
    $p = Test-Connection $target -Count 20 -TimeoutSeconds 2
    $ok = @($p | Where-Object Status -eq 'Success').Latency
    if ($ok.Count) {
        $sorted = $ok | Sort-Object
        "{0,-15} median {1,4} ms | avg {2,4:N0} | max {3,4} | loss {4}%" -f $target, $sorted[[int]($sorted.Count/2)], ($ok | Measure-Object -Average).Average, ($ok | Measure-Object -Maximum).Maximum, [math]::Round(100*(20-$ok.Count)/20)
    } else { "{0,-15} no replies" -f $target }
}

H 'DNS lookup time (uncached names)'
foreach ($d in @($gw, '1.1.1.1', '8.8.8.8')) {
    $m = Measure-Command { Resolve-DnsName ("t$(Get-Random).cloudflare.com") -Server $d -DnsOnly -QuickTimeout -ErrorAction SilentlyContinue | Out-Null }
    "{0,-15} {1,5} ms" -f $d, [int]$m.TotalMilliseconds
}

H 'Nearby Wi-Fi networks (channel congestion)'
$cur = $null; $rows = @()
foreach ($line in (netsh wlan show networks mode=bssid)) {
    if ($line -match '^SSID \d+ : (.*)$') { $ssid = $Matches[1] }
    elseif ($line -match 'Signal\s+:\s+(\d+)%') { $sig = $Matches[1] }
    elseif ($line -match 'Band\s+:\s+(.*)$') { $band = $Matches[1].Trim() }
    elseif ($line -match 'Channel\s+:\s+(\d+)') { $rows += [pscustomobject]@{ SSID = $(if ($ssid) { $ssid } else { '(hidden)' }); Band = $band; Channel = [int]$Matches[1]; Signal = [int]$sig } }
}
$rows | Sort-Object Band, Channel | Format-Table -AutoSize | Out-String -Width 120
"2.4 GHz channels in use: " + (($rows | Where-Object Band -like '2.4*' | Group-Object Channel | ForEach-Object { "ch$($_.Name)x$($_.Count)" }) -join ' ')

H 'Wi-Fi adapter settings'
Get-NetAdapterAdvancedProperty -Name $alias | Where-Object DisplayName -match 'Power|Band|Roam|Transmit|802\.11|bandwidth' |
    ForEach-Object { "{0,-28}: {1}" -f $_.DisplayName, $_.DisplayValue }
