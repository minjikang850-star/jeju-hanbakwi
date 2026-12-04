# 바당올레 — 처음 한 번 설치 (서버 · 웹 · 앱)
# 쓰는 법 (저장소 맨 위에서):  powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1
# 이미 있는 설정 파일(.env, .env.local, env.json)은 덮어쓰지 않습니다. 비밀 값은 직접 채웁니다.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Copy-IfMissing($from, $to) {
  if (-not (Test-Path $to)) {
    Copy-Item $from $to
    Write-Host "  만들었어요: $to  (열어서 값을 채우세요)"
  } else {
    Write-Host "  이미 있어요: $to"
  }
}

Write-Host '[1/3] 서버 (api) — 파이썬 가상환경과 패키지'
Push-Location "$root\api"
if (-not (Test-Path '.venv\Scripts\python.exe')) { python -m venv .venv }
& .\.venv\Scripts\python.exe -m pip install -q -r requirements-dev.txt
Copy-IfMissing '.env.example' '.env'
Pop-Location

Write-Host '[2/3] 웹 (web) — npm 패키지'
Push-Location "$root\web"
npm install --no-fund --no-audit
Copy-IfMissing '.env.local.example' '.env.local'
Pop-Location

Write-Host '[3/3] 앱 (app) — Flutter 패키지 (Flutter 가 없으면 건너뜀)'
if (Get-Command flutter -ErrorAction SilentlyContinue) {
  Push-Location "$root\app"
  flutter pub get
  Copy-IfMissing 'env.example.json' 'env.json'
  Pop-Location
} else {
  Write-Host '  flutter 명령이 없어 건너뜁니다. 앱은 docs/app-run.md 를 보고 설치하세요.'
}

Write-Host ''
Write-Host '설치 끝. 켜기:  powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1'
