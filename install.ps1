# Installs (or updates) Quiet on Windows from the latest GitHub release.
#
#   irm https://raw.githubusercontent.com/stanleykinkelaar/Quiet/main/install.ps1 | iex
#
# Per-user install, no admin prompt. Uninstall from Settings, Apps, as usual.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$base = 'https://github.com/stanleykinkelaar/Quiet/releases/latest/download'
$setup = Join-Path $env:TEMP 'QuietSetup.exe'

Write-Host 'Downloading Quiet...'
Invoke-WebRequest -Uri "$base/QuietSetup.exe" -OutFile $setup -UseBasicParsing

# Check the download against the release's SHA256SUMS, the same list the
# in-app updater checks, so a broken or swapped download is never run.
$sums = (Invoke-WebRequest -Uri "$base/SHA256SUMS" -UseBasicParsing).Content
if ($sums -is [byte[]]) { $sums = [System.Text.Encoding]::UTF8.GetString($sums) }
$expected = $null
foreach ($line in $sums -split "`n") {
    $parts = $line.Trim() -split '\s+'
    if ($parts.Count -eq 2 -and $parts[1].TrimStart('*') -eq 'QuietSetup.exe') { $expected = $parts[0] }
}
if (-not $expected) { Remove-Item $setup -ErrorAction SilentlyContinue; throw 'QuietSetup.exe is not listed in SHA256SUMS' }
$actual = (Get-FileHash -Path $setup -Algorithm SHA256).Hash
if ($actual -ne $expected) {
    Remove-Item $setup -ErrorAction SilentlyContinue
    throw 'QuietSetup.exe does not match its checksum; nothing was installed'
}

# Setup cannot replace a running copy.
Get-Process -Name quiet -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 500

Write-Host 'Installing...'
$process = Start-Process -FilePath $setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait -PassThru
Remove-Item $setup -ErrorAction SilentlyContinue
if ($process.ExitCode -ne 0) { throw "Setup failed with exit code $($process.ExitCode)" }

Start-Process (Join-Path $env:LOCALAPPDATA 'Programs\Quiet\quiet.exe')
Write-Host 'Quiet is installed and running. Press Ctrl+Alt+Space anywhere to capture a task.'
