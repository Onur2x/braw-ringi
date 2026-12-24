@echo off
rem Brawl Ringi - Android debug APK (gradle build)
rem Kullanim: tools\export_android.bat
setlocal
set "ROOT=%~dp0.."
pushd "%ROOT%"

set "ANDROID_HOME=D:\akvaryum\.toolchain\sdk"
set "ANDROID_SDK_ROOT=D:\akvaryum\.toolchain\sdk"
set "JAVA_HOME=D:\akvaryum\.toolchain\jdk17"
set "GODOT=D:\akvaryum\.toolchain\godot48\Godot_v4.8-stable_win64_console.exe"
set "SRC_ZIP=%APPDATA%\Godot\export_templates\4.8.stable\android_source.zip"

if not exist "build\android" mkdir "build\android"

rem Android build sablonu (android_source.zip) yoksa kur
if not exist "android\build\build.gradle" (
  echo [brawl] Android build sablonu kuruluyor...
  if not exist "android\build" mkdir "android\build"
  powershell -NoProfile -Command "Expand-Archive -LiteralPath '%SRC_ZIP%' -DestinationPath 'android\build' -Force"
  if errorlevel 1 (
    echo [brawl] HATA: android_source.zip bulunamadi: %SRC_ZIP%
    popd
    exit /b 1
  )
  > "android\.build_version" echo 4.8.stable
)

if not exist "assets\icon_192.png" (
  echo [brawl] Uygulama ikonlari uretiliyor...
  "%GODOT%" --headless --path "%ROOT%" --script res://tests/make_icons.gd >> "build\android\export.log" 2>&1
  "%GODOT%" --headless --path "%ROOT%" --import >> "build\android\export.log" 2>&1
)

echo [brawl] APK derleniyor... (log: build\android\export.log)
"%GODOT%" --headless --path "%ROOT%" --export-debug "Android" "%ROOT%\build\android\BrawlRingi-debug.apk" > "build\android\export.log" 2>&1
set "RC=%ERRORLEVEL%"
echo EXPORT_EXIT=%RC%
popd
exit /b %RC%
