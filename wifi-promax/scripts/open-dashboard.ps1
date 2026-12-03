# Opens Wifi Dashboard ProMax next to the tuning, on Windows. It only watches.
#   pwsh -NoProfile -File open-dashboard.ps1 -Check   says whether it is on this computer. Changes nothing.
#   pwsh -NoProfile -File open-dashboard.ps1          starts it and opens the browser. Downloads it first if needed (about 50 KB).
#   pwsh -NoProfile -File open-dashboard.ps1 -Stop    stops the copy this script started.
param([switch]$Check, [switch]$Stop)
$ErrorActionPreference = 'Stop'
$port = if ($env:WIFITUNER_DASH_PORT) { $env:WIFITUNER_DASH_PORT } else { '8765' }
$url = "http://127.0.0.1:$port/"
$homeDir = if ($env:WIFITUNER_DASH_HOME) { $env:WIFITUNER_DASH_HOME } else { Join-Path $env:USERPROFILE 'Wifi ProMax' }
$pidFile = Join-Path $env:USERPROFILE '.wifi-promax-dashboard.pid'
$here = Split-Path $PSScriptRoot -Parent
$zipUrl = 'https://github.com/esomatrix/wifi-promax/releases/latest/download/wifi-promax-windows.zip'

function Test-Answers {
  try { (Invoke-WebRequest -Uri $url -TimeoutSec 5 -UseBasicParsing).Content -match 'Wifi Dashboard ProMax' } catch { $false }
}
function Find-It {
  foreach ($d in (Join-Path $here 'dashboard'), (Join-Path $homeDir 'dashboard')) {
    if (Test-Path (Join-Path $d 'server.py')) { return $d }
  }
}
function Find-Python {
  # Windows has a fake "python" that only opens the Store, so check that each one really runs.
  foreach ($try in @(@('py', '-3'), @('python'))) {
    if (-not (Get-Command $try[0] -ErrorAction SilentlyContinue)) { continue }
    try {
      $exe = & $try[0] @($try | Select-Object -Skip 1) -c 'import sys; print(sys.executable if sys.version_info[0] == 3 else str())' 2>$null
      if ($LASTEXITCODE -eq 0 -and $exe) { return "$exe".Trim() }
    } catch { }
  }
}
function Show-Page { if (-not $env:WIFITUNER_NO_BROWSER) { Start-Process $url } }

if ($Check) {
  $found = Find-It
  if (Test-Answers) { "RUNNING $url" }
  elseif ($found) { "FOUND $found" }
  else { "NOT HERE. Starting it downloads about 50 KB from $zipUrl into `"$homeDir`"." }
  exit 0
}
if ($Stop) {
  $id = if (Test-Path $pidFile) { [int](Get-Content $pidFile -TotalCount 1) } else { 0 }
  $proc = if ($id) { Get-CimInstance Win32_Process -Filter "ProcessId=$id" } else { $null }
  if ($proc -and $proc.CommandLine -match 'server\.py') {
    Stop-Process -Id $id -Force
    Remove-Item $pidFile
    'STOPPED'
  } else { 'This script has not started a dashboard that is still running.' }
  exit 0
}

if (Test-Answers) { Show-Page; "RUNNING $url (it was already on)"; exit 0 }
$python = Find-Python
if (-not $python) { 'PYTHON MISSING. The dashboard needs Python 3. Carry on without it.'; exit 1 }
$dash = Find-It
if (-not $dash) {
  # Not here yet: get the published package, unpack it aside, and only then put it in place.
  if (Test-Path $homeDir) { "`"$homeDir`" exists but has no dashboard in it. Nothing was changed."; exit 1 }
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
  New-Item -ItemType Directory $tmp | Out-Null
  try {
    try { Invoke-WebRequest -Uri $zipUrl -OutFile (Join-Path $tmp 'p.zip') -TimeoutSec 120 -UseBasicParsing }
    catch { 'The download did not work. Carry on without the dashboard.'; exit 1 }
    Expand-Archive (Join-Path $tmp 'p.zip') (Join-Path $tmp 'out')
    $new = Join-Path $tmp 'out/Wifi ProMax'
    if (-not (Test-Path (Join-Path $new 'dashboard/server.py'))) { 'The download was not the dashboard. Nothing was installed.'; exit 1 }
    Copy-Item $new $homeDir -Recurse
  } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
  $dash = Join-Path $homeDir 'dashboard'
  "DOWNLOADED to $homeDir"
}
# --no-memory: with its page closed, this copy sends nothing.
$p = Start-Process $python -ArgumentList "`"$(Join-Path $dash 'server.py')`"", '--no-memory' -WindowStyle Hidden -PassThru
Set-Content $pidFile $p.Id
foreach ($i in 1..40) {
  if (Test-Answers) { Show-Page; "RUNNING $url"; exit 0 }
  Start-Sleep -Milliseconds 500
}
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Remove-Item $pidFile -ErrorAction SilentlyContinue
'The dashboard did not start. Carry on without it.'
exit 1
