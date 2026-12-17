# Build ki, install it to %LOCALAPPDATA%\Programs\ki and add it to the Start menu.
# Everything else (start at login, the shortcut, providers) is set up from ki's own
# popup: open "ki" from the Start menu after this.
#
#   powershell -ExecutionPolicy Bypass -File install.ps1
#
# Needs Rust (rustup) and the Visual Studio Build Tools ("Desktop development with C++").
# -SkipBuild installs target\release\ki.exe as it is.
param([switch]$SkipBuild)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if (-not $SkipBuild) {
    cargo build --release -p ki
    if ($LASTEXITCODE -ne 0) { throw "cargo build failed" }
}

$dir = Join-Path $env:LOCALAPPDATA 'Programs\ki'
$exe = Join-Path $dir 'ki.exe'
New-Item -ItemType Directory -Force $dir | Out-Null

# Stop a running ki so the new binary takes over.
Get-Process ki -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | Stop-Process -Force
Start-Sleep -Milliseconds 300
Copy-Item 'target\release\ki.exe' $exe -Force

$programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $programs 'ki.lnk'))
$link.TargetPath = $exe
$link.WorkingDirectory = $dir
$link.Description = 'Ask about selected text'
$link.Save()

# If start at login was already on, start the new binary now, as login would.
$run = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue
if ($run -and $run.ki) {
    Start-Process $exe -ArgumentList 'daemon'
}

Write-Host "Installed $exe"
Write-Host "Open ki from the Start menu to finish setup."
