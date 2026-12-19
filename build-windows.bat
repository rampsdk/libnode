@rem RAMP - Build Windows

@rem Node.js as a shared library: libnode.dll, its import library and the headers, packed as one zip with its SHA-256.
@rem Needs Visual Studio 2022 (17.6 or newer, before 18), Python 3 and NASM on PATH.
@echo off
setlocal
set VERSION=%1
if "%VERSION%"=="" (
    echo usage: build-windows.bat ^<version, as 22.24.0^>
    exit /b 2
)
set ROOT=%~dp0
set PACKAGE=libnode-%VERSION%-win-x64
set SDK=%ROOT%out\%PACKAGE%

pushd "%ROOT%node" || exit /b 1
for %%f in ("%ROOT%fixes\*.patch") do (
    echo applying %%~nxf
    git apply --whitespace=nowarn "%%f" || exit /b 1
)
call vcbuild.bat release x64 dll no-cctest vs2022 nonpm nocorepack || exit /b 1
if exist "%SDK%" rmdir /s /q "%SDK%"
python tools\install.py install --headers-only --is-win --dest-dir "%SDK%" --prefix "\" --build-dir out\Release --config-gypi-path config.gypi --silent || exit /b 1
popd

del "%SDK%\include\node\common.gypi" "%SDK%\include\node\config.gypi" 2>nul
mkdir "%SDK%\lib" "%SDK%\bin"
copy /y "%ROOT%node\out\Release\libnode.lib" "%SDK%\lib\" >nul || exit /b 1
copy /y "%ROOT%node\out\Release\libnode.dll" "%SDK%\bin\" >nul || exit /b 1
copy /y "%ROOT%node\LICENSE" "%SDK%\LICENSE" >nul || exit /b 1

powershell -NoProfile -Command "Compress-Archive -Path '%SDK%\*' -DestinationPath '%ROOT%out\%PACKAGE%.zip' -Force; (Get-FileHash '%ROOT%out\%PACKAGE%.zip' -Algorithm SHA256).Hash + '  %PACKAGE%.zip' | Set-Content -Encoding ascii '%ROOT%out\%PACKAGE%.zip.sha256'" || exit /b 1
type "%ROOT%out\%PACKAGE%.zip.sha256"
