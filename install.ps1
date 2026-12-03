# Installs the "wifi-promax" skill for Claude Code (current Windows user).
# Usage (PowerShell, from the unzipped folder):  .\install.ps1
# If an older copy is already installed, it is moved aside as a backup, not deleted.
$src  = Join-Path $PSScriptRoot 'wifi-promax'
$dest = Join-Path $HOME '.claude\skills\wifi-promax'
if (-not (Test-Path (Join-Path $src 'SKILL.md'))) { Write-Error "SKILL.md not found next to this script."; exit 1 }
New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
if (Test-Path $dest) {
    # Backups live outside the skills folder so Claude Code does not load them as a second skill.
    $backupRoot = Join-Path $HOME '.claude\skill-backups'
    New-Item -ItemType Directory -Force $backupRoot | Out-Null
    $backup = Join-Path $backupRoot ("wifi-promax-{0}" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    Move-Item $dest $backup
    Write-Host "Existing copy moved to $backup"
}
Copy-Item $src $dest -Recurse
Get-ChildItem $dest -Recurse -File | Unblock-File
Write-Host "Installed to $dest"
Write-Host "Open Claude Code (any folder) and say:  tune my wifi"
