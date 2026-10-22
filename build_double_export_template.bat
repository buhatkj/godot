@echo off
setlocal EnableDelayedExpansion

:: Godot build script for Windows with Double Precision and no .NET/C# support.
:: Place this file in the root of your Godot source directory and run it.

cd /d "%~dp0"

:: Configuration --------------------------------------------------------
:: Build target: editor, template_debug, or template_release.
set "TARGET=template_release"

:: Target CPU architecture: x86_32, x86_64, arm64, or auto.
set "ARCH=x86_64"
:: -----------------------------------------------------------------------

if not exist "SConstruct" (
    echo Error: This script must be run from the root of the Godot source directory.
    exit /b 1
)

echo Building Godot Export template for Windows with double precision and no .NET support...
scons platform=windows target=%TARGET% arch=%ARCH% module_mono_enabled=no precision=double
if errorlevel 1 (
    echo Error: SCons build failed.
    exit /b 1
)

echo Build complete.
