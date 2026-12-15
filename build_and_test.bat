@echo off
setlocal

:: Build both unit-test variants, run unit tests, then build the double-precision editor.
:: Optional arguments are forwarded to run_unit_tests.bat.
call "%~dp0build_single_unittest.bat"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
    echo Error: Single precision unit test build failed. Tests will not run. >&2
    exit /b %RESULT%
)

call "%~dp0build_double_unittest.bat"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
    echo Error: Double precision unit test build failed. Tests will not run. >&2
    exit /b %RESULT%
)

call "%~dp0run_unit_tests.bat" %*
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
    echo Error: Unit tests failed. Double precision editor build will not run. >&2
    exit /b %RESULT%
)

call "%~dp0build_double.bat"
exit /b %ERRORLEVEL%