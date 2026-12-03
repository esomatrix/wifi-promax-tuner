# Safe PC network tweaks with automatic rollback. Run elevated.
# Neither change disconnects Wi-Fi.
# The settings found before the first run are saved to tweaks-state.json,
# and -Undo puts back exactly those (not just "automatic").
param([switch]$Undo)
$ErrorActionPreference = 'Stop'
$log   = Join-Path $PSScriptRoot 'tweaks-log.txt'
$state = Join-Path $PSScriptRoot 'tweaks-state.json'
function Log($m){ $l = "[{0}] {1}" -f (Get-Date -Format s), $m; $l | Tee-Object -FilePath $log -Append }

$if = (Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' -and $_.NdisPhysicalMedium -eq 9 } | Select-Object -First 1).Name
if (-not $if) { $if = 'Wi-Fi' }
Log "Interface: $if"
$wifiPower = '19cbb8fa-5279-450e-9fac-8a3d5fedd0c1'   # Wireless Adapter Settings
$wifiPowerMode = '12bbebe6-58d6-4636-95bb-3217ef867c1a' # Power Saving Mode

# DNS servers the user typed in by hand (empty list = automatic, from the router).
function Get-StaticDns($family) {
    try {
        $guid = (Get-NetAdapter -Name $if).InterfaceGuid
        $key  = "HKLM:\SYSTEM\CurrentControlSet\Services\$family\Parameters\Interfaces\$guid"
        $v = (Get-ItemProperty -Path $key -Name NameServer -ErrorAction Stop).NameServer
        if ($v) { return @($v -split '[,\s]+' | Where-Object { $_ }) }
    } catch {}
    return @()
}
# Current "Wi-Fi power saving on battery" value (0 = max performance ... 3 = max saving).
function Get-WifiPowerDc {
    try {
        $q = powercfg /query SCHEME_CURRENT $wifiPower $wifiPowerMode | Out-String
        $m = [regex]::Match($q, 'Current DC Power Setting Index:\s*0x([0-9a-fA-F]+)')
        if ($m.Success) { return [Convert]::ToInt32($m.Groups[1].Value, 16) }
    } catch {}
    return $null
}
function Restore-Dns($s) {
    Set-DnsClientServerAddress -InterfaceAlias $if -ResetServerAddresses
    $v4 = @($s.dns4 | Where-Object { $_ }); $v6 = @($s.dns6 | Where-Object { $_ })
    if ($v4.Count) { Set-DnsClientServerAddress -InterfaceAlias $if -ServerAddresses $v4 }
    if ($v6.Count) { Set-DnsClientServerAddress -InterfaceAlias $if -ServerAddresses $v6 }
    Clear-DnsClientCache
    if ($v4.Count -or $v6.Count) { return "DNS restored to your earlier servers: $(@($v4 + $v6) -join ', ')" }
    return 'DNS back to automatic (from the router), as it was before.'
}

if ($Undo) {
    if (Test-Path $state) {
        $s = Get-Content $state -Raw | ConvertFrom-Json
        Log ('UNDO: ' + (Restore-Dns $s))
        $p = if ($null -ne $s.powerDc) { [int]$s.powerDc } else { 2 }
        powercfg /setdcvalueindex SCHEME_CURRENT $wifiPower $wifiPowerMode $p
        powercfg /setactive SCHEME_CURRENT
        Log "UNDO: Wi-Fi power saving on battery back to its earlier value ($p)."
        Remove-Item $state -Force
    } else {
        # No saved state (tweaks never applied by this version): fall back to Windows defaults.
        Set-DnsClientServerAddress -InterfaceAlias $if -ResetServerAddresses
        powercfg /setdcvalueindex SCHEME_CURRENT $wifiPower $wifiPowerMode 2
        powercfg /setactive SCHEME_CURRENT
        Clear-DnsClientCache
        Log 'UNDO: no saved state found - DNS set to automatic, battery Wi-Fi power saving set to the Windows default.'
    }
    return
}

# 0) Save the original settings once. A second run must not overwrite them.
if (-not (Test-Path $state)) {
    $s = [pscustomobject]@{
        interface = $if
        dns4      = @(Get-StaticDns 'Tcpip')
        dns6      = @(Get-StaticDns 'Tcpip6')
        powerDc   = Get-WifiPowerDc
        savedAt   = (Get-Date -Format s)
    }
    $s | ConvertTo-Json | Set-Content $state -Encoding utf8
    Log "Saved original settings to $state"
} else {
    $s = Get-Content $state -Raw | ConvertFrom-Json
    Log "Original settings already saved on $($s.savedAt) - keeping them."
}

# 1) DNS: Cloudflare + Google instead of the slow router DNS
$before = (Get-DnsClientServerAddress -InterfaceAlias $if -AddressFamily IPv4).ServerAddresses
Log "DNS before: $($before -join ', ')"
Set-DnsClientServerAddress -InterfaceAlias $if -ServerAddresses @('1.1.1.1','8.8.8.8')
Set-DnsClientServerAddress -InterfaceAlias $if -ServerAddresses @('2606:4700:4700::1111','2001:4860:4860::8888') -ErrorAction SilentlyContinue
Clear-DnsClientCache

# Self-test: if names stop resolving, roll back immediately to what was there before
$ok = 0
foreach ($d in 'google.com','cloudflare.com','microsoft.com') {
    try { Resolve-DnsName $d -DnsOnly -QuickTimeout -ErrorAction Stop | Out-Null; $ok++ } catch {}
}
if ($ok -lt 2) {
    Log ("DNS self-test FAILED ($ok/3) - rolled back. " + (Restore-Dns $s))
} else {
    Log "DNS set to 1.1.1.1 / 8.8.8.8 - self-test passed ($ok/3)."
}

# 2) Wi-Fi power saving: max performance on battery too (AC is already max)
powercfg /setdcvalueindex SCHEME_CURRENT $wifiPower $wifiPowerMode 0
powercfg /setactive SCHEME_CURRENT
Log 'Wi-Fi power saving on battery set to Maximum Performance.'
Log 'Done. To undo: run this script with -Undo.'
Start-Sleep 4
