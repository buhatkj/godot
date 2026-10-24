@echo off
setlocal

:: Requires the tests=yes build produced by build_double_unittest.bat.
:: Run all tests: run_unit_tests.bat
:: Filter tests:  run_unit_tests.bat --test-case="*[String]*"
:: List options: run_unit_tests.bat --help
set "GODOT_BINARY=%~dp0bin\godot.windows.editor.double.x86_64.console.exe"

if not exist "%GODOT_BINARY%" (
    echo Error: Godot binary not found at "%GODOT_BINARY%". >&2
    echo Run build_double_unittest.bat to compile Godot with unit test support. >&2
    exit /b 1
)

pushd "%~dp0"
if errorlevel 1 exit /b 1

"%GODOT_BINARY%" --test %*
set "TEST_EXIT_CODE=%ERRORLEVEL%"

popd
exit /b %TEST_EXIT_CODE%