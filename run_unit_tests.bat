@echo off
setlocal

:: Requires the tests=yes builds from build_double_unittest.bat and build_single_unittest.bat.
:: Run all tests: run_unit_tests.bat
:: Filter tests:  run_unit_tests.bat --test-case="*[String]*"
:: List options: run_unit_tests.bat --help
set "GODOT_DOUBLE_BINARY=%~dp0bin\godot.windows.editor.double.x86_64.console.exe"
set "GODOT_SINGLE_BINARY=%~dp0bin\godot.windows.editor.x86_64.console.exe"

if not exist "%GODOT_DOUBLE_BINARY%" (
    echo Error: Godot binary not found at "%GODOT_DOUBLE_BINARY%". >&2
    echo Run build_double_unittest.bat to compile Godot with unit test support. >&2
    exit /b 1
)

if not exist "%GODOT_SINGLE_BINARY%" (
    echo Error: Godot binary not found at "%GODOT_SINGLE_BINARY%". >&2
    echo Run build_single_unittest.bat to compile Godot with unit test support. >&2
    exit /b 1
)

pushd "%~dp0"
if errorlevel 1 exit /b 1

echo Running double precision unit tests...
"%GODOT_DOUBLE_BINARY%" --test %*
set "TEST_EXIT_CODE=%ERRORLEVEL%"

echo Running single precision unit tests...
"%GODOT_SINGLE_BINARY%" --test %*
if "%TEST_EXIT_CODE%"=="0" set "TEST_EXIT_CODE=%ERRORLEVEL%"

popd
exit /b %TEST_EXIT_CODE%