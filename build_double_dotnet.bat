@echo off
setlocal EnableDelayedExpansion

:: Godot build script for Windows with Double Precision and .NET/C# support.
:: Place this file in the root of your Godot source directory and run it.

cd /d "%~dp0"

:: Configuration --------------------------------------------------------
:: Build target: editor, template_debug, or template_release.
set "TARGET=editor"

:: Target CPU architecture: x86_32, x86_64, arm64, or auto.
set "ARCH=x86_64"

:: Local NuGet source directory for development .NET packages.
:: The script will create this folder if it does not exist.
set "LOCAL_NUGET_SOURCE=%USERPROFILE%\MyLocalNugetSource"

:: Set to "no" to skip generating .NET glue and building managed assemblies.
set "BUILD_ASSEMBLIES=yes"
:: -----------------------------------------------------------------------

if not exist "SConstruct" (
    echo Error: This script must be run from the root of the Godot source directory.
    exit /b 1
)

echo Building Godot for Windows with double precision and .NET support...
scons platform=windows target=%TARGET% arch=%ARCH% module_mono_enabled=yes precision=double
if errorlevel 1 (
    echo Error: SCons build failed.
    exit /b 1
)

set "EDITOR_BINARY=bin\godot.windows.editor.double.%ARCH%.mono.exe"

if not exist "%EDITOR_BINARY%" (
    echo Warning: Expected editor binary was not found at %EDITOR_BINARY%
    if "%BUILD_ASSEMBLIES%"=="yes" (
        echo .NET glue and assemblies will not be generated.
    )
) else (
    echo Generating .NET glue...
    "%EDITOR_BINARY%" --headless --generate-mono-glue modules/mono/glue
    if errorlevel 1 (
        echo Error: Glue generation failed.
        exit /b 1
    )

    if "%BUILD_ASSEMBLIES%"=="yes" (
        echo Building managed .NET assemblies...
        if not exist "%LOCAL_NUGET_SOURCE%" mkdir "%LOCAL_NUGET_SOURCE%"
        python modules\mono\build_scripts\build_assemblies.py --godot-output-dir ./bin --push-nupkgs-local "%LOCAL_NUGET_SOURCE%" --precision=double --godot-platform=windows
        if errorlevel 1 (
            echo Error: Assembly build failed.
            exit /b 1
        )
    )
)

echo Build complete.
