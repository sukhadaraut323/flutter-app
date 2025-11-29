@echo off
echo Building Android APK...
echo.

cd android
call gradlew assembleDebug
cd ..

echo.
echo Build complete!
echo.
echo Debug APK location:
echo   %CD%\android\app\build\outputs\apk\debug\app-debug.apk
echo   %CD%\build\app\outputs\apk\debug\app-debug.apk
echo.
echo To install on connected device, run:
echo   adb install android\app\build\outputs\apk\debug\app-debug.apk
echo.
pause
