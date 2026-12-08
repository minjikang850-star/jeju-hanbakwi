# 바당올레 — 로컬에서 켜기
#   서버 http://localhost:8000/docs  ·  웹 http://localhost:3000  (-App 을 붙이면 앱도 http://localhost:5050)
# 쓰는 법 (저장소 맨 위에서):
#   powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1
#   powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1 -App
# 끄기는 stop.ps1. 켠 프로그램의 번호(PID)와 기록(log)은 .run 폴더에 둡니다. (git 에 올리지 않음)
param([switch]$App)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$run = Join-Path $root '.run'
New-Item -ItemType Directory -Force $run | Out-Null

# 그 포트를 이미 누가 쓰고 있으면(이미 켜져 있으면) 또 켜지 않습니다.
function Test-Port($port) {
  return [bool](Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
}

function Start-Part($name, $port, $file, $arguments, $dir) {
  if (Test-Port $port) {
    Write-Host "  $name : 이미 켜져 있어요 (포트 $port)"
    return
  }
  $p = Start-Process -FilePath $file -ArgumentList $arguments -WorkingDirectory $dir -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput "$run\$name.log" -RedirectStandardError "$run\$name.err.log"
  Set-Content "$run\$name.pid" $p.Id
  Write-Host "  $name : 켜는 중 (PID $($p.Id), 기록 .run\$name.log)"
}

$python = Join-Path $root 'api\.venv\Scripts\python.exe'
if (-not (Test-Path $python)) { throw '서버 가상환경이 없어요. 먼저 scripts\setup.ps1 을 실행하세요.' }
if (-not (Test-Path (Join-Path $root 'api\.env'))) { Write-Host '  주의: api\.env 가 없어요. 서버가 DB 에 연결하지 못합니다.' }

Write-Host '바당올레 켜기'
Start-Part 'api' 8000 $python '-m uvicorn main:app --reload --port 8000' (Join-Path $root 'api')
# npm 은 .cmd 라서 cmd 로 부릅니다.
Start-Part 'web' 3000 'cmd.exe' '/c npm run dev' (Join-Path $root 'web')

if ($App) {
  # 앱(Flutter)은 웹으로 한 번 빌드(1분쯤)한 뒤 http://localhost:5050 으로 띄웁니다. 서버 주소는 이 PC 의 localhost:8000
  # (flutter run 은 키 입력을 기다리는 창이 있어야 해서, 숨긴 창으로 켜고 끄기 쉬운 이 방법을 씁니다)
  if (-not (Test-Port 5050)) {
    Write-Host '  app : 웹으로 빌드하는 중...'
    Push-Location (Join-Path $root 'app')
    flutter build web --dart-define-from-file=env.json --dart-define=API_URL=http://localhost:8000 | Out-Null
    $built = $LASTEXITCODE -eq 0
    Pop-Location
    if (-not $built) { throw '앱 빌드가 실패했어요. app 폴더에서 flutter build web 을 직접 실행해 오류를 보세요.' }
  }
  Start-Part 'app' 5050 $python ('-m http.server 5050 --bind 127.0.0.1 --directory "' + (Join-Path $root 'app\build\web') + '"') $root
}

# 켜질 때까지 잠깐 기다립니다. (웹은 처음에 20초쯤 걸릴 수 있음)
$ports = @(8000, 3000)
if ($App) { $ports += 5050 }
$deadline = (Get-Date).AddSeconds(90)
while ((Get-Date) -lt $deadline -and ($ports | Where-Object { -not (Test-Port $_) })) { Start-Sleep -Seconds 1 }

Write-Host ''
foreach ($port in $ports) {
  $state = if (Test-Port $port) { '켜짐' } else { '아직 안 켜짐 — .run 폴더의 기록(log)을 보세요' }
  Write-Host "  localhost:$port  $state"
}
Write-Host ''
Write-Host '웹: http://localhost:3000   서버: http://localhost:8000/docs'
if ($App) { Write-Host '앱: http://localhost:5050' }
Write-Host '끄기: powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1'
