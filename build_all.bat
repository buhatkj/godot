@echo off
setlocal EnableDelayedExpansion

:: Master build script for Windows Godot builds.
:: Runs all configured build variants in sequence and stops if any fail.

cd /d "%~dp0"

if not exist "SConstruct" (
    echo Error: This script must be run from the root of the Godot source directory.
    exit /b 1
)

echo Building all configured Godot Windows variants...

call "%~dp0\build_single_dotnet.bat"
if errorlevel 1 (
    echo Error: Single precision .NET build failed. Stopping.
    exit /b 1
)

call "%~dp0\build_double_dotnet.bat"
if errorlevel 1 (
    echo Error: Double precision .NET build failed. Stopping.
    exit /b 1
)

call "%~dp0\build_single.bat"
if errorlevel 1 (
    echo Error: Single precision no-.NET build failed. Stopping.
    exit /b 1
)

call "%~dp0\build_double.bat"
if errorlevel 1 (
    echo Error: Double precision no-.NET build failed. Stopping.
    exit /b 1
)

call "%~dp0\build_double_export_template.bat"
if errorlevel 1 (
    echo Error: Double precision no-.NET export template build failed. Stopping.
    exit /b 1
)

call "%~dp0\build_double_export_template_debug.bat"
if errorlevel 1 (
    echo Error: Double precision no-.NET debug export template build failed. Stopping.
    exit /b 1
)

echo All builds completed successfully.
