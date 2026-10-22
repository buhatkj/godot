@echo off
setlocal EnableDelayedExpansion

:: Godot build script for Windows with Double Precision and no .NET/C# support.
:: Place this file in the root of your Godot source directory and run it.

cd /d "%~dp0"

:: Configuration --------------------------------------------------------
:: Build target: editor, template_debug, or template_release.
set "TARGET=editor"

:: Target CPU architecture: x86_32, x86_64, arm64, or auto.
set "ARCH=x86_64"
:: -----------------------------------------------------------------------

if not exist "SConstruct" (
    echo Error: This script must be run from the root of the Godot source directory.
    exit /b 1
)

echo Building Godot for Windows with double precision and no .NET support...
scons platform=windows target=%TARGET% arch=%ARCH% module_mono_enabled=no precision=double voxel_tests=yes
if errorlevel 1 (
    echo Error: SCons build failed.
    exit /b 1
)

set "EDITOR_BINARY=bin\godot.windows.editor.double.%ARCH%.exe"

if not exist "%EDITOR_BINARY%" (
    echo Warning: Expected editor binary was not found at %EDITOR_BINARY%
) else (
    echo Editor binary created successfully.
)

echo Build complete.
