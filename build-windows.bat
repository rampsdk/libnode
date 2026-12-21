@rem RAMP - Build Windows

@rem Node.js as a shared library: libnode.dll, its import library and the headers, packed as one zip with its SHA-256.
@rem Needs Visual Studio 2022 (17.6 or newer, before 18), Python 3 and NASM on PATH.
@echo off
setlocal
set LIBNODE_VERSION=%1
if "%LIBNODE_VERSION%"=="" (
    echo usage: build-windows.bat ^<version, as 22.24.0^>
    exit /b 2
)
set LIBNODE_ROOT=%~dp0
set LIBNODE_PACKAGE=libnode-%LIBNODE_VERSION%-win-x64
set LIBNODE_SDK=%LIBNODE_ROOT%out\%LIBNODE_PACKAGE%

pushd "%LIBNODE_ROOT%node" || exit /b 1
for %%f in ("%LIBNODE_ROOT%fixes\*.patch") do (
    echo applying %%~nxf
    git apply --whitespace=nowarn "%%f" || exit /b 1
)
call vcbuild.bat release x64 dll no-cctest vs2022 nonpm nocorepack || exit /b 1
if exist "%LIBNODE_SDK%" rmdir /s /q "%LIBNODE_SDK%"
python tools\install.py install --headers-only --is-win --dest-dir "%LIBNODE_SDK%" --prefix / --build-dir out\Release --config-gypi-path config.gypi --silent || exit /b 1
popd

del "%LIBNODE_SDK%\include\node\common.gypi" "%LIBNODE_SDK%\include\node\config.gypi" 2>nul
mkdir "%LIBNODE_SDK%\lib" "%LIBNODE_SDK%\bin"
copy /y "%LIBNODE_ROOT%node\out\Release\libnode.lib" "%LIBNODE_SDK%\lib\" >nul || exit /b 1
copy /y "%LIBNODE_ROOT%node\out\Release\libnode.dll" "%LIBNODE_SDK%\bin\" >nul || exit /b 1
copy /y "%LIBNODE_ROOT%node\LICENSE" "%LIBNODE_SDK%\LICENSE" >nul || exit /b 1

@rem Windows' own tar (bsdtar; a Git for Windows tar earlier on PATH makes no zip), not Compress-Archive: the paths inside
@rem use forward slashes, which every platform's unzip reads
if exist "%LIBNODE_ROOT%out\%LIBNODE_PACKAGE%.zip" del "%LIBNODE_ROOT%out\%LIBNODE_PACKAGE%.zip"
"%SystemRoot%\System32\tar.exe" -a -c -f "%LIBNODE_ROOT%out\%LIBNODE_PACKAGE%.zip" -C "%LIBNODE_SDK%" include lib bin LICENSE || exit /b 1
powershell -NoProfile -Command "(Get-FileHash '%LIBNODE_ROOT%out\%LIBNODE_PACKAGE%.zip' -Algorithm SHA256).Hash + '  %LIBNODE_PACKAGE%.zip' | Set-Content -Encoding ascii '%LIBNODE_ROOT%out\%LIBNODE_PACKAGE%.zip.sha256'" || exit /b 1
type "%LIBNODE_ROOT%out\%LIBNODE_PACKAGE%.zip.sha256"
