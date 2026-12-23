:: Build script for appveyor, https://www.appveyor.com
:: Builds one version linked against wxWidgets 3.2 (Win32) or 3.3 (x64)

@echo off
setlocal enabledelayedexpansion

set "SCRIPTDIR=%~dp0"
set "GIT_HOME=C:\Program Files\Git"

:: %CONFIGURATION% comes from appveyor.yml, set a default if invoked elsewise.
if "%CONFIGURATION%" == "" set "CONFIGURATION=RelWithDebInfo"

:: Win32 and x64 need different dependencies
if /I "%PLATFORM%"=="x64" (
  call %SCRIPTDIR%..\buildwin\win_deps_x64.bat
) else (
  call %SCRIPTDIR%..\buildwin\win_deps.bat wx32
  if exist %SCRIPTDIR%..\cache\wx-config.bat call %SCRIPTDIR%..\cache\wx-config.bat
)

:: Gettext (msgfmt, msgmerge) comes with Poedit. Install it if missing.
set "POEDIT64=C:\Program Files\Poedit\GettextTools\bin"
set "POEDIT32=C:\Program Files (x86)\Poedit\GettextTools\bin"
where msgfmt >nul 2>&1
if errorlevel 1 if not exist "!POEDIT64!\msgfmt.exe" if not exist "!POEDIT32!\msgfmt.exe" choco install -y poedit
set "PATH=!PATH!;!POEDIT64!;!POEDIT32!"
where msgfmt || (echo ERROR: msgfmt.exe not found & exit /b 1)
where msgmerge || (echo ERROR: msgmerge.exe not found & exit /b 1)
echo USING wxWidgets_LIB_DIR: !wxWidgets_LIB_DIR!
echo USING wxWidgets_ROOT_DIR: !wxWidgets_ROOT_DIR!

if not defined VCINSTALLDIR (
  for /f "tokens=* USEBACKQ" %%p in (
    `"%programfiles(x86)%\Microsoft Visual Studio\Installer\vswhere" ^
    -latest -property installationPath`
  ) do call "%%p\Common7\Tools\vsDevCmd.bat"
)

if exist build (rmdir /s /q build)
mkdir build && cd build

set "GENERATOR_PLATFORM=Win32"
set "OCPN_TARGET=msvc-wx32;10;x86"
if /I "%PLATFORM%"=="x64" (
  set "GENERATOR_PLATFORM=x64"
  set "OCPN_TARGET=msvc-64;10;x86_64"
)

cmake -A %GENERATOR_PLATFORM% -G "Visual Studio 17 2022" ^
    -DCMAKE_GENERATOR_PLATFORM=%GENERATOR_PLATFORM% ^
    -DCMAKE_BUILD_TYPE=%CONFIGURATION% ^
    -DwxWidgets_LIB_DIR=!wxWidgets_LIB_DIR! ^
    -DwxWidgets_ROOT_DIR=!wxWidgets_ROOT_DIR! ^
    -DOCPN_TARGET_TUPLE="%OCPN_TARGET%" ^
    .. || exit /b 1
cmake --build . --target tarball --config %CONFIGURATION% || exit /b 1

:: Display dependencies debug info
echo import glob; import subprocess > ldd.py
echo lib = glob.glob("app/*/plugins/*.dll")[0] >> ldd.py
echo subprocess.call(['dumpbin', '/dependents', lib], shell=True) >> ldd.py
python ldd.py

echo Uploading artifact
call upload.bat || exit /b 1

echo Pushing updates to catalog
python %SCRIPTDIR%..\ci\git-push || exit /b 1
cd ..
