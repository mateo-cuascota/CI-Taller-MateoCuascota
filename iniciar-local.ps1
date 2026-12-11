# Inicia la app en local: 8080 (proceso Java independiente) y 8081 (contenedor Docker con reinicio automatico).
# Uso: powershell -ExecutionPolicy Bypass -File .\iniciar-local.ps1
$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot

$jar     = 'target\plantilla-ci-spring-1.0.0.jar'
$pidFile = Join-Path $env:TEMP 'ci-taller-8080.pid'
$logOut  = Join-Path $env:TEMP 'ci-taller-8080.log'
$logErr  = Join-Path $env:TEMP 'ci-taller-8080.err.log'

# Ejecuta un comando nativo sin que su salida por stderr se trate como error; devuelve el codigo de salida.
function Invoke-Nativo([scriptblock]$Comando) {
    $previo = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & $Comando | Out-Host } finally { $ErrorActionPreference = $previo }
    return $LASTEXITCODE
}

function Stop-Java8080 {
    $con = Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $con) { return }
    $proc = Get-CimInstance Win32_Process -Filter ("ProcessId = " + $con.OwningProcess)
    if ($proc -and $proc.Name -like 'java*' -and $proc.CommandLine -like '*plantilla-ci-spring*') {
        Write-Host ("Deteniendo la app anterior en 8080 (PID " + $con.OwningProcess + ")...")
        Stop-Process -Id $con.OwningProcess -Force
        Start-Sleep -Seconds 2
    } else {
        throw "El puerto 8080 lo usa otro programa (PID $($con.OwningProcess)). Cierralo y vuelve a ejecutar."
    }
}

function Test-Saludo([int]$Puerto) {
    try {
        $r = Invoke-WebRequest -Uri ("http://localhost:$Puerto/api/saludo?nombre=Ana") -UseBasicParsing -TimeoutSec 3
        return ($r.StatusCode -eq 200)
    } catch { return $false }
}

# 1. Requisitos
Write-Host '== Comprobando requisitos =='
$codigo = Invoke-Nativo { docker info --format '{{.ServerVersion}}' }
if ($codigo -ne 0) { throw 'Docker no responde. Abre Docker Desktop y vuelve a ejecutar.' }
if (-not (Get-Command java -ErrorAction SilentlyContinue)) { throw 'No se encontro Java en el PATH. Instala un JDK 17 o superior.' }
if (-not (Get-Command mvn -ErrorAction SilentlyContinue))  { throw 'No se encontro Maven (mvn) en el PATH. Instalalo y vuelve a ejecutar.' }

# 2. Detener la app anterior (el JAR queda bloqueado en Windows mientras corre) y compilar
Stop-Java8080
Write-Host '== Compilando y probando: mvn -B clean verify =='
$codigo = Invoke-Nativo { mvn -B clean verify }
if ($codigo -ne 0) { throw 'mvn -B clean verify fallo. Revisa las pruebas arriba; no se inicio nada.' }
if (-not (Test-Path $jar)) { throw "No se genero $jar." }

# 3. App en 8080 como proceso independiente.
# Se crea con WMI (Win32_Process) para que NO dependa de esta consola ni de su "job": sigue viva al cerrar la terminal.
Write-Host '== Iniciando la app en 8080 =='
$cmdLinea = 'cmd.exe /c ""java" -jar "' + $jar + '" > "' + $logOut + '" 2> "' + $logErr + '""'
$inicio = New-CimInstance -ClassName Win32_ProcessStartup -ClientOnly -Property @{ ShowWindow = [uint16]0 }
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmdLinea; CurrentDirectory = $PSScriptRoot; ProcessStartupInformation = $inicio }
if ($r.ReturnValue -ne 0) { throw ("No se pudo iniciar Java (codigo " + $r.ReturnValue + ").") }

# 4. Contenedor en 8081 con reinicio automatico
Write-Host '== Docker: reconstruyendo ci-taller =='
$null = Invoke-Nativo { docker rm -f ci-taller }
$codigo = Invoke-Nativo { docker build -t myapp:latest . }
if ($codigo -ne 0) { throw 'docker build fallo.' }
$codigo = Invoke-Nativo { docker run -d --name ci-taller --restart unless-stopped -p 8081:8080 myapp:latest }
if ($codigo -ne 0) { throw 'docker run fallo.' }

# 5. Esperar a que respondan
Write-Host '== Esperando a que respondan los puertos (hasta 60 s) =='
$limite = (Get-Date).AddSeconds(60)
$ok8080 = $false; $ok8081 = $false
while ((Get-Date) -lt $limite -and -not ($ok8080 -and $ok8081)) {
    if (-not $ok8080) { $ok8080 = Test-Saludo 8080 }
    if (-not $ok8081) { $ok8081 = Test-Saludo 8081 }
    if (-not ($ok8080 -and $ok8081)) { Start-Sleep -Seconds 2 }
}

# PID real de Java = quien escucha en 8080
$con = Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
$javaPid = if ($con) { $con.OwningProcess } else { $r.ProcessId }
Set-Content -Path $pidFile -Value $javaPid

Write-Host ''
Write-Host '== Resumen =='
Write-Host ("App local    http://localhost:8080   " + $(if ($ok8080) { 'OK' } else { 'NO RESPONDE (ver ' + $logErr + ')' }))
Write-Host ("Docker       http://localhost:8081   " + $(if ($ok8081) { 'OK' } else { 'NO RESPONDE (docker logs ci-taller)' }))
Write-Host ("PID 8080     " + $javaPid + "  (archivo: " + $pidFile + ")")
Write-Host ("Log 8080     " + $logOut)
Write-Host 'Para detener todo: powershell -ExecutionPolicy Bypass -File .\detener-local.ps1'
if (-not ($ok8080 -and $ok8081)) { throw 'Alguno de los puertos no respondio en 60 s.' }
Start-Process 'http://localhost:8080'
