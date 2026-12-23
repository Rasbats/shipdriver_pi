@echo off
setlocal

rem Place this file in the plugin root (next to CMakeLists.txt).
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"
if errorlevel 1 goto :fail

rem Run from the script's own folder, wherever it is started from
cd /d "%~dp0"

set "CONFIGURATION=RelWithDebInfo"
set "WXDIR=%CD%\cache\wxWidgets-3.4.0"
set "WXLIB=%WXDIR%\lib\vc14x_x64_dll"

if not exist "%WXDIR%\include\wx\wx.h" echo ERROR: wxWidgets headers not found in "%WXDIR%" & goto :fail
if not exist "%WXLIB%\wxbase*.lib" echo ERROR: wxWidgets x64 libs not found in "%WXLIB%" & goto :fail

rem CMake prefers forward slashes
set "WXDIR=%WXDIR:\=/%"
set "WXLIB=%WXLIB:\=/%"

echo USING wxWidgets_ROOT_DIR: %WXDIR%
echo USING wxWidgets_LIB_DIR:  %WXLIB%

if exist build rmdir /s /q build
if exist build echo ERROR: could not remove the build folder. Close Visual Studio and retry. & goto :fail

rem Nothing, not even a space, may follow a ^ on these lines
cmake -S . -B build -G "Visual Studio 17 2022" -A x64 ^
  "-DwxWidgets_ROOT_DIR=%WXDIR%" ^
  "-DwxWidgets_LIB_DIR=%WXLIB%" ^
  "-DOCPN_TARGET_TUPLE=msvc-64;10;x86_64"
if errorlevel 1 goto :fail

cmake --build build --config %CONFIGURATION% --target tarball
if errorlevel 1 goto :fail

echo.
echo BUILD OK. The tarball and its XML metadata are in the build folder.
dir /b build\*.tar.gz build\*.xml
goto :end

:fail
echo.
echo BUILD FAILED. See the first error above.

:end
cmd /k
