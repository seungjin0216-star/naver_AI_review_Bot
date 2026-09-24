@echo off
chcp 65001 > nul
cd /d "%~dp0"

REM ============================================================
REM  노트북이 안 자게 설정 - 관리자 권한으로 실행하세요
REM  (파일에 오른쪽 클릭 -> 관리자 권한으로 실행)
REM
REM  왜 만들었나 (2026-09-25)
REM    사장님: "노트북 모니터를 닫았는데도 계속 돌아가게 한 것 같긴 한데
REM             왜 풀렸을까. 아무것도 안 만지고 잘 됐었는데"
REM
REM    아무것도 안 만져도 풀립니다. 흔한 이유 셋:
REM      1) 윈도우 큰 업데이트 후 전원 설정이 기본값으로 돌아감
REM      2) 어댑터가 빠져 "배터리 사용 중" 설정이 적용됨 (설정이 두 벌입니다)
REM      3) 덮개 설정만 걸고 "절전 시간"은 안 껐음 (별개 설정입니다)
REM
REM  주의: 장식선에 한글/특수문자를 쓰지 마세요. cmd 가 명령어로 오해합니다.
REM ============================================================

net session >nul 2>&1
if %errorLevel% neq 0 (
  echo.
  echo   [X] 관리자 권한이 필요합니다.
  echo       이 파일에 오른쪽 클릭 -^> "관리자 권한으로 실행"
  echo.
  pause
  exit /b
)

echo.
echo ============================================================
echo   지금 상태
echo ============================================================
echo.
echo [덮개를 닫으면]
powercfg /q SCHEME_CURRENT SUB_BUTTONS LIDACTION | findstr /C:"전원 설정 인덱스" /C:"Power Setting Index"
echo     0 = 아무 것도 안 함 ^(이게 맞습니다^)
echo     1 = 절전   2 = 최대 절전   3 = 종료
echo.
echo [절전으로 들어가는 시간]
powercfg /q SCHEME_CURRENT SUB_SLEEP STANDBYIDLE | findstr /C:"전원 설정 인덱스" /C:"Power Setting Index"
echo     0x00000000 = 안 잠 ^(이게 맞습니다^)
echo.

echo ============================================================
echo   다시 걸기
echo ============================================================
echo.

REM 덮개를 닫아도 아무 것도 안 함 - 전원 연결 / 배터리 둘 다
REM ⚠️ 둘 다 걸어야 합니다. 어댑터가 빠지면 배터리 설정이 적용됩니다.
powercfg /setacvalueindex SCHEME_CURRENT SUB_BUTTONS LIDACTION 0
powercfg /setdcvalueindex SCHEME_CURRENT SUB_BUTTONS LIDACTION 0
echo   OK  덮개를 닫아도 안 잠 ^(전원 연결 + 배터리^)

REM 절전으로 안 들어감
REM ⚠️ 덮개 설정과 별개입니다. 이것만 남아 있으면 덮개와 무관하게 잠듭니다.
powercfg /change standby-timeout-ac 0
powercfg /change standby-timeout-dc 0
echo   OK  절전으로 안 들어감

REM 최대 절전도 끔
powercfg /change hibernate-timeout-ac 0
powercfg /change hibernate-timeout-dc 0
echo   OK  최대 절전 안 함

REM 하드디스크는 안 끔 (크롤러가 쓰다 멈추는 것을 막음)
powercfg /change disk-timeout-ac 0
echo   OK  하드디스크 안 끔

REM 화면은 꺼도 됩니다. 화면이 꺼진다고 프로그램이 멈추지는 않습니다.
powercfg /change monitor-timeout-ac 10
echo   OK  화면은 10분 뒤 꺼짐 ^(프로그램은 계속 돕니다^)

powercfg /setactive SCHEME_CURRENT

echo.
echo ============================================================
echo   다시 확인
echo ============================================================
echo.
echo [덮개를 닫으면]
powercfg /q SCHEME_CURRENT SUB_BUTTONS LIDACTION | findstr /C:"전원 설정 인덱스" /C:"Power Setting Index"
echo.
echo   둘 다 0 이면 제대로 걸린 것입니다.
echo.
echo   [주의] 윈도우가 크게 업데이트되면 또 풀릴 수 있습니다.
echo      리뷰봇이나 크롤러가 며칠 멈추면 이 파일을 다시 실행해 보세요.
echo.
pause
