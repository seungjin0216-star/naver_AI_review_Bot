@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion
cd /d "%~dp0"

REM ============================================================
REM  리뷰봇 진단 - 두 번 눌러 실행하세요
REM
REM  왜 만들었나 (2026-09-25)
REM    「로그인이 풀렸다」로 보이는 증상의 원인이 세 가지나 됩니다.
REM      1) 봇용 크롬이 꺼짐
REM      2) 네이버가 자동화로 알아보고 리뷰만 막음
REM      3) 진짜로 세션이 만료됨
REM    화면만 봐서는 구분이 안 되어 엉뚱한 곳을 봅니다. 실제로 그랬습니다.
REM
REM  주의: 장식선에 한글/특수문자를 쓰지 마세요.
REM        cmd 가 명령어로 오해합니다 (2026-09-16 에 실제로 겪음)
REM ============================================================

echo.
echo ============================================================
echo   리뷰봇 진단
echo ============================================================
echo.

REM ---- 1. 봇용 크롬이 떠 있나 ----
echo [1] 봇용 크롬 (포트 9222)
curl -s -m 3 http://localhost:9222/json/version > "%TEMP%\botchk.txt" 2>nul
if %errorlevel%==0 (
  echo     OK  - 크롬이 떠 있습니다
  for /f "tokens=2 delims=:" %%a in ('findstr /C:"Browser" "%TEMP%\botchk.txt"') do echo     %%a
) else (
  echo     [X] 크롬이 꺼져 있습니다
  echo         -^> 이것만으로도 "로그인 만료"처럼 보입니다
  echo         -^> 아래 2번을 보고 어느 방식인지 확인하세요
)
del "%TEMP%\botchk.txt" 2>nul
echo.

REM ---- 2. 어느 방식으로 붙는가 ----
echo [2] 붙는 방식
if exist ".env" (
  findstr /C:"CHROME_DEBUG_PORT" .env > nul 2>&1
  if !errorlevel!==0 (
    for /f "tokens=2 delims==" %%a in ('findstr /C:"CHROME_DEBUG_PORT" .env') do set PORTVAL=%%a
    if "!PORTVAL!"=="" (
      echo     [주의] CHROME_DEBUG_PORT 가 비어 있습니다
      echo         -^> 봇 전용 프로필로 띄웁니다
      echo         -^> 네이버가 자동화로 알아보고 리뷰를 막을 수 있습니다
    ) else (
      echo     OK  - 평소 쓰는 크롬에 붙습니다 ^(포트 !PORTVAL!^)
      echo         이 방식이 네이버 눈에 사람과 구별되지 않습니다
    )
  ) else (
    echo     [주의] .env 에 CHROME_DEBUG_PORT 가 없습니다
    echo         -^> 봇 전용 프로필로 띄웁니다
    echo         -^> 2026-09-07 에 이 방식이 막혀서 고생했습니다
  )
) else (
  echo     [X] .env 파일이 없습니다
)
echo.

REM ---- 3. 지금 붙어 있는 크롬이 누구 것인가 ----
REM
REM ⚠️ 2026-09-25 — 여기가 중요합니다.
REM    전에는 C:\chrome-bot 폴더만 봤습니다. 그런데 [2]가 「사장님 크롬에 붙는다」인데도
REM    「세션이 없다」고 나와 서로 모순됐습니다. 사장님이 헷갈리셨습니다.
REM
REM    진짜로 봐야 할 것은 「지금 포트에 떠 있는 크롬에 무엇이 열려 있나」 입니다.
REM      about:blank 하나뿐  -^> 봇이 스스로 띄운 빈 크롬 (로그인 없음)
REM      네이버 탭이 있음     -^> 사장님 크롬. 정상
echo [3] 지금 붙어 있는 크롬
curl -s -m 3 http://localhost:9222/json/list > "%TEMP%\tabs.json" 2>nul
if %errorlevel%==0 (
  findstr /C:"naver" "%TEMP%\tabs.json" > nul
  if !errorlevel!==0 (
    echo     OK  - 네이버 탭이 열려 있습니다. 사장님 크롬입니다
  ) else (
    findstr /C:"about:blank" "%TEMP%\tabs.json" > nul
    if !errorlevel!==0 (
      echo     [X] about:blank 만 있습니다
      echo         봇이 스스로 띄운 빈 크롬입니다. 여기엔 네이버 로그인이 없습니다
      echo         -^> 이것이 "로그인 만료"의 진짜 원인입니다
      echo         -^> 크롬켜기.bat 을 실행하세요
    ) else (
      echo     [주의] 크롬은 있는데 네이버 탭이 없습니다
      echo         -^> 그 크롬에서 new.smartplace.naver.com 에 로그인하세요
    )
  )
) else (
  echo     [X] 포트 9222 에 아무도 없습니다
  echo         -^> 크롬켜기.bat 을 실행하세요
)
del "%TEMP%\tabs.json" 2>nul
echo.

REM ---- 4. PM2 가 돌고 있나 ----
echo [4] 자동 실행 (PM2)
call pm2 list 2>nul | findstr /C:"review" > nul
if %errorlevel%==0 (
  call pm2 list
) else (
  echo     [주의] PM2 에 리뷰봇이 없거나 PM2 가 없습니다
)
echo.

echo ============================================================
echo   무엇을 하면 되나
echo ============================================================
echo.
echo   [3] 이 X 이면  -^>  크롬켜기.bat 을 두 번 누르세요
echo                     그것이 거의 모든 경우의 답입니다
echo.
echo   그 뒤에 크롬에서 new.smartplace.naver.com 에 리뷰가 보이는지 보고,
echo   보이면  pm2 restart naver-review-bot
echo.
echo   그래도 안 되면 이 화면을 통째로 찍어서 보내주세요.
echo.
pause
