@echo off
setlocal enabledelayedexpansion

pushd "%~dp0" >nul

set "CONFIG=Release"
set "CONFIG_LOWER=release"
set "MODE=publish"
set "TARGET="
set "LAUNCHER=src\TShockLauncher\TShockLauncher.csproj"

:parse_args
if "%~1"=="" goto :args_done
set "ARG=%~1"
if /i "%ARG%"=="-h" goto :show_help
if /i "%ARG%"=="--help" goto :show_help
if /i "%ARG%"=="help" goto :show_help
if /i "%ARG%"=="--debug" (
    set "CONFIG=Debug"
    set "CONFIG_LOWER=debug"
    shift
    goto :parse_args
)
if /i "%ARG%"=="-d" (
    set "CONFIG=Debug"
    set "CONFIG_LOWER=debug"
    shift
    goto :parse_args
)
if /i "%ARG%"=="pack" (
    set "MODE=pack"
    shift
    goto :parse_args
)
if /i "%ARG%"=="sln" (
    set "MODE=sln"
    shift
    goto :parse_args
)
if /i "%ARG%"=="clean" (
    set "MODE=clean"
    shift
    goto :parse_args
)
if /i "%ARG%"=="clean-all" (
    set "MODE=clean-all"
    shift
    goto :parse_args
)
if not defined TARGET (
    set "TARGET=%ARG%"
    shift
    goto :parse_args
)
echo error: unexpected argument "%ARG%" >&2
goto :fail

:args_done
if "%MODE%"=="sln" (
    dotnet build TShockBE.sln -c %CONFIG%
    if errorlevel 1 goto :fail
    goto :ok
)

if "%MODE%"=="clean" (
    if exist "dist" rmdir /s /q "dist"
    echo Cleaned dist\.
    goto :ok
)

if "%MODE%"=="clean-all" (
    if exist "dist" rmdir /s /q "dist"
    if exist ".temp" rmdir /s /q ".temp"
    echo Cleaned dist\ and .temp\.
    goto :ok
)

if not defined TARGET set "TARGET=win-x64"

if /i "%TARGET%"=="all" (
    set "RIDS=win-x64 linux-x64 linux-arm64 linux-arm"
) else (
    call :resolve_rid "%TARGET%" RIDS
    if errorlevel 1 goto :fail
)

for %%R in (%RIDS%) do (
    echo === Publishing %%R (%CONFIG%) ===
    dotnet publish "%LAUNCHER%" -r %%R -c %CONFIG% --no-self-contained
    if errorlevel 1 goto :fail

    if "%MODE%"=="pack" (
        call :pack_rid "%%R"
        if errorlevel 1 goto :fail
    )
)

goto :ok

:resolve_rid
set "_IN=%~1"
set "_OUT="
if /i "%_IN%"=="win" set "_OUT=win-x64"
if /i "%_IN%"=="win-x64" set "_OUT=win-x64"
if /i "%_IN%"=="linux" set "_OUT=linux-x64"
if /i "%_IN%"=="linux-x64" set "_OUT=linux-x64"
if /i "%_IN%"=="arm64" set "_OUT=linux-arm64"
if /i "%_IN%"=="linux-arm64" set "_OUT=linux-arm64"
if /i "%_IN%"=="arm" set "_OUT=linux-arm"
if /i "%_IN%"=="linux-arm" set "_OUT=linux-arm"
if not defined _OUT (
    echo error: unknown target "%_IN%". Supported: win, linux, arm64, arm, all ^(or full RIDs^). >&2
    exit /b 1
)
set "%~2=%_OUT%"
exit /b 0

:pack_rid
set "_RID=%~1"
set "_SRC=dist\%CONFIG_LOWER%\%_RID%"
set "_PKGDIR=dist\packages"
if not exist "%_PKGDIR%" mkdir "%_PKGDIR%"
if /i "%_RID:~0,4%"=="win-" (
    set "_ARCHIVE=%_PKGDIR%\TShockBE-%_RID%.zip"
    if exist "!_ARCHIVE!" del /f /q "!_ARCHIVE!"
    tar -a -cf "!_ARCHIVE!" -C "%_SRC%" .
) else (
    set "_ARCHIVE=%_PKGDIR%\TShockBE-%_RID%.tar.gz"
    if exist "!_ARCHIVE!" del /f /q "!_ARCHIVE!"
    tar -czf "!_ARCHIVE!" -C "%_SRC%" .
)
if errorlevel 1 exit /b 1
echo Packaged !_ARCHIVE!
exit /b 0

:show_help
echo Usage: build [command] [target] [--debug]
echo.
echo Targets:
echo   win ^| win-x64          Publish Windows x64 ^(default on Windows^)
echo   linux ^| linux-x64      Publish Linux x64
echo   arm64 ^| linux-arm64    Publish Linux ARM64
echo   arm ^| linux-arm        Publish Linux ARM
echo   all                    Publish all 4 targets
echo.
echo Commands:
echo   pack [target]          Publish and archive into dist\packages\
echo   sln                    Build TShockBE.sln without publishing
echo   clean                  Remove dist\
echo   clean-all              Remove dist\ and .temp\
echo.
echo Options:
echo   -d, --debug            Build Debug instead of Release
echo   -h, --help             Show this help
goto :ok

:ok
popd >nul
exit /b 0

:fail
popd >nul
exit /b 1
