# 바당올레 — 로컬에서 끄기 (start.ps1 로 켠 서버 · 웹 · 앱)
# 쓰는 법 (저장소 맨 위에서):  powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1
# 1) .run 폴더에 적어 둔 번호(PID)의 프로그램과 그 아래 프로그램을 끄고
# 2) 그래도 8000 · 3000 · 5050 포트를 쓰는 프로그램이 남아 있으면 그것도 끕니다.
#    (VS Code 작업이나 다른 터미널로 켠 서버도 이 포트면 함께 꺼집니다)
$root = Split-Path -Parent $PSScriptRoot
$run = Join-Path $root '.run'

Write-Host '바당올레 끄기'
foreach ($name in 'api', 'web', 'app') {
  $pidFile = Join-Path $run "$name.pid"
  if (Test-Path $pidFile) {
    $id = Get-Content $pidFile
    # /T: 아래에 딸린 프로그램(node, uvicorn 의 자식 등)까지
    taskkill /PID $id /T /F 2>$null | Out-Null
    Remove-Item $pidFile -ErrorAction SilentlyContinue
    Write-Host "  $name : 껐어요 (PID $id)"
  }
}

foreach ($port in 8000, 3000, 5050) {
  $owners = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty OwningProcess -Unique
  foreach ($id in $owners) {
    if ($id -gt 0) {
      taskkill /PID $id /T /F 2>$null | Out-Null
      Write-Host "  포트 $port 를 쓰던 프로그램을 껐어요 (PID $id)"
    }
  }
}
Write-Host '끝.'
