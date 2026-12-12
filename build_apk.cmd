@echo off
cd /d "%~dp0"

call flutter build apk --release
if errorlevel 1 exit /b %errorlevel%

if not exist "build\app\outputs\flutter-apk\app-release.apk" (
  echo Flutter completed without creating the expected APK.
  exit /b 1
)

move /Y "build\app\outputs\flutter-apk\app-release.apk" "build\app\outputs\flutter-apk\PennyWise.apk"
if errorlevel 1 exit /b %errorlevel%

echo Created build\app\outputs\flutter-apk\PennyWise.apk
