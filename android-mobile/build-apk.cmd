@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
set "RESULT=1"

if defined JAVA_HOME (
    if not exist "%JAVA_HOME%\bin\javac.exe" (
        echo ERROR: JAVA_HOME must point to a JDK, not a JRE.
        goto finish
    )
) else (
    where /q javac.exe
    if errorlevel 1 (
        echo ERROR: Install JDK 17 and set JAVA_HOME or add it to PATH.
        goto finish
    )
)

if not defined ANDROID_HOME if defined ANDROID_SDK_ROOT set "ANDROID_HOME=%ANDROID_SDK_ROOT%"
if not defined ANDROID_HOME if defined LOCALAPPDATA set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
if not defined ANDROID_HOME (
    echo ERROR: Android SDK not found. Set ANDROID_HOME.
    goto finish
)
set "ANDROID_SDK_ROOT=%ANDROID_HOME%"
set "APKSIGNER=%ANDROID_HOME%\build-tools\36.0.0\apksigner.bat"
if not exist "%ANDROID_HOME%\platforms\android-36\android.jar" (
    echo ERROR: Install Android SDK Platform 36 in Android Studio SDK Manager.
    goto finish
)
if not exist "%APKSIGNER%" (
    echo ERROR: Install Android SDK Build-Tools 36.0.0 in Android Studio SDK Manager.
    goto finish
)

echo [1/3] Building debug APK...
call "%~dp0gradlew.bat" --no-daemon :app:assembleDebug
if errorlevel 1 goto finish

echo [2/3] Verifying APK signature...
set "APK_SOURCE=app\build\outputs\apk\debug\app-debug.apk"
if not exist "%APK_SOURCE%" (
    echo ERROR: Gradle did not produce the expected APK.
    goto finish
)
call "%APKSIGNER%" verify --verbose "%APK_SOURCE%"
if errorlevel 1 goto finish

echo [3/3] Exporting APK and SHA-256...
if not exist "dist\" mkdir "dist"
if errorlevel 1 goto finish
set "KVIDEO_APK_OUT=dist\KVideo-Android-debug.apk"
set "KVIDEO_APK_SUM=dist\SHA256SUMS.txt"
copy /Y "%APK_SOURCE%" "%KVIDEO_APK_OUT%" >nul
if errorlevel 1 goto finish
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $hash=(Get-FileHash -Algorithm SHA256 -LiteralPath $env:KVIDEO_APK_OUT).Hash.ToLowerInvariant(); Set-Content -LiteralPath $env:KVIDEO_APK_SUM -Encoding ASCII -Value ($hash + '  KVideo-Android-debug.apk')"
if errorlevel 1 goto finish

echo.
echo APK: "%CD%\%KVIDEO_APK_OUT%"
echo SHA-256: "%CD%\%KVIDEO_APK_SUM%"
set "RESULT=0"

:finish
if not "%RESULT%"=="0" echo ERROR: This packaging run failed. The dist folder may contain old or incomplete output.
popd
if /i not "%~1"=="--no-pause" pause
exit /b %RESULT%
