@echo off
setlocal

:: Build both precision variants, then run unit tests.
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
exit /b %ERRORLEVEL%