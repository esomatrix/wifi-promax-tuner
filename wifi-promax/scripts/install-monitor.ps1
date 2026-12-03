# Installs Wifi ProMax Tuner to %LOCALAPPDATA%\WifiTuner and takes a sample every 30 min while you're logged in.
# The task stops by itself after 7 days, so it cannot keep using mobile data forever.
# Data use: about 2 MB per sample = roughly 96 MB a day if the PC is on all day.
#   Lighter:  .\install-monitor.ps1 -EveryMinutes 60 -DownloadBytes 1000000   (about 24 MB a day)
# Uninstall:  .\install-monitor.ps1 -Uninstall
param([switch]$Uninstall, [int]$EveryMinutes = 30, [int]$Days = 7, [int]$DownloadBytes = 2000000)
$dest = Join-Path $env:LOCALAPPDATA 'WifiTuner'
$task = 'WifiTuner Monitor'
if ($Uninstall) {
    Unregister-ScheduledTask -TaskName $task -Confirm:$false -ErrorAction SilentlyContinue
    Write-Host "Task removed. Data kept in $dest"; return
}
if ($EveryMinutes -lt 5) { $EveryMinutes = 5 }
if ($Days -lt 1) { $Days = 1 }
New-Item -ItemType Directory -Force $dest | Out-Null
Copy-Item (Join-Path $PSScriptRoot '*.ps1') $dest -Force
$existing = Join-Path $PSScriptRoot 'data.csv'
if ((Test-Path $existing) -and -not (Test-Path (Join-Path $dest 'data.csv'))) { Copy-Item $existing $dest }

$pwsh = (Get-Command pwsh).Source
$action  = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless `"$pwsh`" -NoProfile -ExecutionPolicy Bypass -File `"$dest\monitor.ps1`" -DownloadBytes $DownloadBytes"
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes $EveryMinutes) -RepetitionDuration (New-TimeSpan -Days $Days)
$set     = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -RunOnlyIfNetworkAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $task -Action $action -Trigger $trigger -Settings $set -Description 'Samples Wi-Fi/4G speed and latency into data.csv' -Force | Out-Null
$perDay = [math]::Round((1440 / $EveryMinutes) * $DownloadBytes / 1e6)
Write-Host "Installed to $dest - sampling every $EveryMinutes min for $Days days (up to about $perDay MB a day). See results: & `"$dest\report.ps1`""
