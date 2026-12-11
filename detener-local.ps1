# Detiene la app en 8080 y el contenedor ci-taller (8081).
# Uso: powershell -ExecutionPolicy Bypass -File .\detener-local.ps1
$ErrorActionPreference = 'Stop'
$pidFile = Join-Path $env:TEMP 'ci-taller-8080.pid'

$detenido = $false
if (Test-Path $pidFile) {
    $guardado = [int](Get-Content $pidFile -ErrorAction SilentlyContinue | Select-Object -First 1)
    $proc = Get-Process -Id $guardado -ErrorAction SilentlyContinue
    if ($proc -and $proc.ProcessName -like 'java*') {
        Stop-Process -Id $guardado -Force
        Write-Host "App detenida (PID $guardado)."
        $detenido = $true
    }
    Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
}
if (-not $detenido) {
    $con = Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($con) {
        $info = Get-CimInstance Win32_Process -Filter ("ProcessId = " + $con.OwningProcess)
        if ($info -and $info.Name -like 'java*') {
            Stop-Process -Id $con.OwningProcess -Force
            Write-Host ("App detenida (PID " + $con.OwningProcess + ").")
        } else {
            Write-Host "El puerto 8080 lo usa otro programa que no es Java; no se toca."
        }
    } else {
        Write-Host 'No habia ninguna app escuchando en 8080.'
    }
}

$previo = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
docker rm -f ci-taller 2>&1 | Out-Host
$ErrorActionPreference = $previo
Write-Host 'Listo.'
