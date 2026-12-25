param(
    [switch]$DryRun,
    [switch]$Status,
    [switch]$SelfTest,
    [string]$ConfigPath = (Join-Path $PSScriptRoot 'bridge.config.json')
)

$ErrorActionPreference = 'Stop'
Import-Module -Name (Join-Path $PSScriptRoot 'GamepadPttBridge.psm1') -Force

if ($SelfTest) {
    if (Test-BridgeLogic) {
        Write-Host 'gamepad-desktop-ptt selftest passed'
        exit 0
    }
    exit 1
}

if ($Status) {
    Get-BridgeStatus -ConfigPath $ConfigPath | Format-List
    exit 0
}

$createdNew = $false
$bridgeMutex = [System.Threading.Mutex]::new($true, 'Local\GamepadDesktopPtt.Bridge', [ref]$createdNew)
if (-not $createdNew) {
    Write-Host 'gamepad-desktop-ptt bridge is already running.'
    exit 0
}
try {
    Start-GamepadPttBridge -ConfigPath $ConfigPath -DryRun:$DryRun
} finally {
    try { $bridgeMutex.ReleaseMutex() } catch { }
    $bridgeMutex.Dispose()
}
