param(
  [string]$Port = '8081',
  [string]$Scenario = 'smoke',
  [string]$DataFile = '..\\data\\voter.csv',
  [string]$K6Path = ''
)

Set-StrictMode -Version Latest

function Find-K6 {
  if ($K6Path -and (Test-Path $K6Path)) { return $K6Path }
  $cmd = Get-Command k6 -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Path }
  $default = 'C:\Program Files\k6\k6.exe'
  if (Test-Path $default) { return $default }
  throw 'k6 binary not found in PATH or default location. Install k6 or pass -K6Path.'
}

$k6 = Find-K6

Write-Host "Starting mock server on port $Port..."
$env:PORT = $Port
$mock = Start-Process -FilePath node -ArgumentList 'perf\mock-server.js' -NoNewWindow -PassThru

try {
  $health = "http://localhost:$Port/actuator/health"
  Write-Host "Waiting for healthcheck $health (timeout 60s)..."
  $max = 60
  $ok = $false
  for ($i=0; $i -lt $max; $i++) {
    try {
      $r = Invoke-RestMethod -Uri $health -Method Get -TimeoutSec 2 -ErrorAction Stop
      if ($r -and ($r.status -eq 'UP' -or $r -is [string])) { $ok = $true; break }
    } catch { Start-Sleep -Seconds 1 }
  }

  if (-not $ok) {
    Write-Warning "Healthcheck did not respond in time. Proceeding anyway (may cause request failures)."
  } else {
    Write-Host "Healthcheck OK"
  }

  Write-Host "Running k6 scenario=$Scenario against http://localhost:$Port ..."
  $env:BASE_URL = "http://localhost:$Port"
  $env:DATA_FILE = $DataFile

  & $k6 run perf/scripts/multas_k6.js --env SCENARIO=$Scenario -o json=perf/results/$Scenario.json

} finally {
  if ($mock -and -not $mock.HasExited) {
    Write-Host 'Stopping mock server...'
    try { Stop-Process -Id $mock.Id -ErrorAction SilentlyContinue } catch {}
  }
}
