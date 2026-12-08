@echo off
REM 바당올레 - 두 번 눌러 실행. 자세한 것은 README 의 "로컬에서 켜고 끄기"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\start.ps1" %*
pause
