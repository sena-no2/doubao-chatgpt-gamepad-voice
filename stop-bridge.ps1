$ErrorActionPreference = 'SilentlyContinue'
$marker = 'gamepad-desktop-ptt'
$processes = Get-CimInstance Win32_Process |
    Where-Object { $_.CommandLine -match $marker -and $_.CommandLine -match 'start-bridge\.ps1' }

if (-not $processes) {
    Write-Host 'No running gamepad-desktop-ptt bridge was found.'
    exit 0
}

foreach ($p in $processes) {
    Stop-Process -Id $p.ProcessId -Force
    Write-Host "Stopped bridge PID $($p.ProcessId)."
}
