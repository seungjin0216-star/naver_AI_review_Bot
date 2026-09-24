@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

REM ============================================================
REM  봇이 붙을 크롬 켜기 - 두 번 눌러 실행하세요
REM
REM  왜 만들었나 (2026-09-25)
REM    크롬이 꺼지면 봇이 "로그인이 풀렸다"고 합니다. 진짜 원인은 크롬입니다.
REM    그때마다 긴 명령어를 치는 것은 무리입니다. 크롬 깔린 자리도 컴퓨터마다 다릅니다.
REM
REM  ⚠️ 이 창으로 뜬 크롬은 닫으면 안 됩니다. 최소화는 괜찮습니다.
REM     바탕화면에 바로가기를 만들어 두시면 편합니다.
REM
REM  주의: 장식선에 한글/특수문자를 쓰지 마세요. cmd 가 명령어로 오해합니다.
REM ============================================================

set PORT=9222

echo.
echo ============================================================
echo   봇이 붙을 크롬 켜기
echo ============================================================
echo.

REM ---- 이미 떠 있나 ----
curl -s -m 3 http://localhost:%PORT%/json/list > "%TEMP%\chk.json" 2>nul
if %errorlevel%==0 (
  findstr /C:"about:blank" "%TEMP%\chk.json" > nul
  set BLANK=!errorlevel!
  findstr /C:"naver" "%TEMP%\chk.json" > nul
  set NAVER=!errorlevel!

  echo   포트 %PORT% 에 크롬이 이미 떠 있습니다.
  if !NAVER!==0 (
    echo   OK  - 네이버 탭이 열려 있습니다. 이대로 두시면 됩니다.
    del "%TEMP%\chk.json" 2>nul
    echo.
    pause
    exit /b
  )
  if !BLANK!==0 (
    echo.
    echo   [주의] 그런데 about:blank 만 있습니다.
    echo       봇이 스스로 띄운 빈 크롬으로 보입니다.
    echo       여기에는 네이버 로그인이 없어서 "로그인 만료"가 납니다.
    echo.
    echo       이 창을 닫고 다시 실행하시겠습니까?
    echo       (크롬을 전부 닫은 뒤 이 파일을 다시 두 번 누르세요)
    del "%TEMP%\chk.json" 2>nul
    echo.
    pause
    exit /b
  )
  echo   탭은 있는데 네이버가 아닙니다. 그 크롬에서 네이버에 로그인해 주세요.
  del "%TEMP%\chk.json" 2>nul
  echo.
  pause
  exit /b
)
del "%TEMP%\chk.json" 2>nul

REM ---- 크롬 찾기 ----
echo   크롬을 찾는 중...
set CHROME=

if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
  set "CHROME=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
)
if not defined CHROME if exist "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" (
  set "CHROME=%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe"
)
if not defined CHROME if exist "%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe" (
  set "CHROME=%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe"
)

REM 그래도 못 찾으면 레지스트리에 물어봅니다
if not defined CHROME (
  for /f "tokens=2*" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe" /ve 2^>nul') do set "CHROME=%%b"
)

if not defined CHROME (
  echo.
  echo   [X] 크롬을 못 찾았습니다.
  echo.
  echo       찾는 법:
  echo       1. 시작 메뉴에서 Chrome 에 오른쪽 클릭
  echo       2. "파일 위치 열기"
  echo       3. 다시 Chrome 에 오른쪽 클릭 - "속성"
  echo       4. "대상" 칸의 경로를 복사해서 보내주세요
  echo.
  pause
  exit /b
)

echo   찾았습니다: !CHROME!
echo.

REM ---- 켜기 ----
REM ⚠️ 이미 크롬이 떠 있으면 디버그 포트가 안 열립니다.
REM    그래서 위에서 "포트에 아무도 없음"을 확인한 뒤에만 여기 옵니다.
REM    하지만 디버그 포트 없이 떠 있는 크롬이 있을 수 있어 한 번 더 알립니다.
tasklist /fi "imagename eq chrome.exe" 2>nul | findstr /i "chrome.exe" > nul
if %errorlevel%==0 (
  echo   [주의] 크롬이 이미 떠 있는데 디버그 포트가 없습니다.
  echo       크롬을 전부 닫아야 합니다. 닫고 아무 키나 누르세요.
  echo       ^(작업 표시줄에 크롬이 하나도 없어야 합니다^)
  echo.
  pause
  tasklist /fi "imagename eq chrome.exe" 2>nul | findstr /i "chrome.exe" > nul
  if !errorlevel!==0 (
    echo   [X] 아직 크롬이 떠 있습니다. 전부 닫고 다시 실행해 주세요.
    echo.
    pause
    exit /b
  )
)

start "" "!CHROME!" --remote-debugging-port=%PORT%
echo   크롬을 켰습니다. 잠시 기다립니다...
timeout /t 4 /nobreak > nul

REM ---- 확인 ----
curl -s -m 5 http://localhost:%PORT%/json/version > nul 2>&1
if %errorlevel%==0 (
  echo.
  echo   OK  봇이 붙을 수 있는 상태입니다.
  echo.
  echo   다음으로 하실 것:
  echo     1. 뜬 크롬에서 https://new.smartplace.naver.com 에 들어가
  echo        리뷰가 보이는지 확인하세요. 로그인 화면이면 로그인하세요.
  echo     2. pm2 restart naver-review-bot
  echo.
  echo   [주의] 이 크롬 창은 닫지 마세요. 최소화는 괜찮습니다.
) else (
  echo.
  echo   [X] 켜지긴 했는데 포트가 안 열렸습니다.
  echo       크롬을 전부 닫고 이 파일을 다시 실행해 주세요.
)
echo.
pause
