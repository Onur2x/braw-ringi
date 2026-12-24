@echo off
rem Brawl Ringi - PC'de oyunu baslat (cift tikla)
rem Kullanim: tools\play_pc.bat
setlocal
chcp 65001 >nul
set "ROOT=%~dp0.."
pushd "%ROOT%"

rem Godot 4.8'i bul: once bilinen yol, sonra PATH
set "GODOT="
if exist "D:\akvaryum\.toolchain\godot48\Godot_v4.8-stable_win64.exe" set "GODOT=D:\akvaryum\.toolchain\godot48\Godot_v4.8-stable_win64.exe"
if not defined GODOT if exist "D:\akvaryum\.toolchain\godot48\Godot_v4.8-stable_win64_console.exe" set "GODOT=D:\akvaryum\.toolchain\godot48\Godot_v4.8-stable_win64_console.exe"
if not defined GODOT for /f "delims=" %%G in ('where godot.exe 2^>nul') do if not defined GODOT set "GODOT=%%G"
if not defined GODOT for /f "delims=" %%G in ('where godot4.exe 2^>nul') do if not defined GODOT set "GODOT=%%G"
if not defined GODOT (
  echo [brawl] HATA: Godot 4.8 bulunamadi.
  echo [brawl] Beklenen konum: D:\akvaryum\.toolchain\godot48\Godot_v4.8-stable_win64.exe
  echo [brawl] Godot'yu PATH'e ekleyip tekrar dene.
  popd
  pause
  exit /b 1
)

rem Ilk calistirma / temiz kopya: sinif onbellegi yoksa once ice aktar
if not exist ".godot\global_script_class_cache.cfg" (
  echo [brawl] Ilk kurulum: proje ice aktariliyor...
  "%GODOT%" --headless --path "%ROOT%" --import >nul 2>&1
)

echo [brawl] Oyun baslatiliyor: %GODOT%
echo [brawl] Klavye: A/D veya ok tuslari yuru, W/Bosluk zipla (havada tekrar bas = CARP), J yumruk, K super, Esc menu
rem Ek argumanlar (orn. --headless --quit-after 5) Godot'a iletilir
"%GODOT%" --path "%ROOT%" %*
set "RC=%ERRORLEVEL%"
echo [brawl] Oyun kapandi. Cikis kodu: %RC%
if not "%RC%"=="0" (
  echo [brawl] Hata olduysa detay: %%APPDATA%%\Godot\app_userdata\Brawl Ringi\logs\godot.log
  pause
)
popd
exit /b %RC%
