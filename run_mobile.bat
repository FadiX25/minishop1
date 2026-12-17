@echo off
setlocal
cd /d "%~dp0"

if exist "stock_agent.private.json" (
  flutter run --dart-define-from-file=stock_agent.private.json %*
) else (
  echo No stock_agent.private.json found. The app will start without the stock assistant.
  flutter run %*
)
exit /b %ERRORLEVEL%
