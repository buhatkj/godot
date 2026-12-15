@echo off
setlocal

set "MODE=%~1"
set "GRASS_TIER_ARG="
if /i "%~2"=="/grass-low" set "GRASS_TIER_ARG=--accretion-u4-grass-low-tier"
if not "%~2"=="" if /i not "%~2"=="/grass-low" (
	echo Unknown option: %~2. Expected /grass-low.
	exit /b 2
)
if "%MODE%"=="" set "MODE=FULL"
if /i "%MODE%"=="/?" goto :help
if /i "%MODE%"=="/help" goto :help
if /i "%MODE%"=="/core" set "MODE=CORE"
if /i "%MODE%"=="/full" set "MODE=FULL"
if /i not "%MODE%"=="CORE" if /i not "%MODE%"=="FULL" (
	echo Usage: %~nx0 [/core^|/full] [/grass-low]
	exit /b 2
)

for %%I in ("%~dp0..\accretion-demo") do set "DEMO=%%~fI"
for %%I in ("%~dp0.") do set "ENGINE_DIR=%%~fI"
set "GODOT=%~dp0bin\godot.windows.editor.double.x86_64.console.exe"

if not exist "%DEMO%\project.godot" (
	echo Error: Accretion demo project not found at "%DEMO%".
	exit /b 1
)

set REPORT_TOOL=powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0regression_report.ps1"
set "STAMP="
for /f "usebackq delims=" %%T in (`%REPORT_TOOL% -Action Stamp`) do set "STAMP=%%T"
if "%STAMP%"=="" (
	echo Error: Unable to run "%~dp0regression_report.ps1" with PowerShell.
	exit /b 1
)
set "REPORT_ROOT=%~dp0regression_reports"
set "RUN_DIR=%REPORT_ROOT%\%STAMP%"
set "REPORT=%REPORT_ROOT%\regression_report_%STAMP%.md"
set "REPORT_OPTIONS=grass tier: reference"
if defined GRASS_TIER_ARG set "REPORT_OPTIONS=grass tier: low"
set "STEP=0"
set "FAILURES=0"
mkdir "%RUN_DIR%"
if errorlevel 1 (
	echo Error: Unable to create report folder "%RUN_DIR%".
	exit /b 1
)

echo ============================================================
echo Accretion build and regression validation (%MODE%)
echo Engine: "%~dp0"
echo Demo:   "%DEMO%"
echo Report: "%REPORT%"
echo ============================================================

echo.
echo [1/2] Build both precisions and run the complete native unit suite.
call :build "Build both precisions and run native unit tests" "%~dp0build_and_test.bat"

echo.
echo [2/2] Build the primary double-precision editor.
call :build "Build double-precision editor" "%~dp0build_double.bat"
rem Every later step runs this editor, so a failed build would test a stale or missing binary.
if errorlevel 1 goto :aborted

if not exist "%GODOT%" (
	echo Error: Required console editor not found at "%GODOT%".
	set "RESULT=1"
	goto :aborted
)

echo.
echo Running headless deterministic and lifecycle regressions.
call :run "Ocean math" --headless --path "%DEMO%" --script "res://showcase/tests/ocean_math_test.gd"
call :run "Native water queries" --headless --path "%DEMO%" --script "res://showcase/tests/water_query_test.gd"
call :run "Buoyant reference body" --headless --fixed-fps 60 --path "%DEMO%" --script "res://showcase/tests/buoyancy_test.gd"
call :run "Buoyant boat-shaped reference body" --headless --fixed-fps 60 --path "%DEMO%" --script "res://showcase/tests/buoyancy_boat_test.gd"
call :run "Planet creation" --headless --path "%DEMO%" --script "res://showcase/tests/planet_creation_test.gd"
call :run "Building-site terrain and collision regression" --headless --path "%DEMO%" --script "res://showcase/tests/building_site_test.gd"
call :run "Building-site ground-level travel" --headless --path "%DEMO%" --script "res://showcase/tests/building_site_travel_test.gd"
call :run "Planet profiles" --headless --path "%DEMO%" --script "res://showcase/tests/planet_profile_test.gd"
call :run "Profile-owned ocean" --headless --path "%DEMO%" --script "res://showcase/tests/profile_ocean_test.gd"
call :run "Terrain shape baseline" --headless --path "%DEMO%" --script "res://showcase/tests/terrain_shape_test.gd"
call :run "Isolated long-ray fixture" --headless --path "%DEMO%" --script "res://showcase/tests/long_ray_regression.gd"
call :run "Terrain appearance benchmark self-test" --headless --path "%DEMO%" --script "res://showcase/tests/terrain_appearance_benchmark_test.gd"
call :run "Scatter capacity benchmark self-test" --headless --path "%DEMO%" --script "res://showcase/tests/scatter_capacity_benchmark_test.gd"
call :run "Ecosystem preset regression" --headless --path "%DEMO%" --script "res://showcase/tests/ecosystem_presets_test.gd"
call :run "Demo menu regression" --headless --path "%DEMO%" --script "res://showcase/tests/demo_menu_test.gd"
call :run "Mixed hitch profile self-test" --headless --path "%DEMO%" --script "res://showcase/tests/mixed_hitch_profile_test.gd"
call :run "Experimental channel buoyancy and transport" --headless --path "%DEMO%" --script "res://showcase/tests/channel_buoyancy_test.gd"
call :run "Channel scene save and deterministic reload" --headless --path "%DEMO%" --script "res://showcase/tests/channel_serialization_test.gd"
call :run "Showcase source channel compatibility" --headless --path "%DEMO%" --script "res://showcase/tests/channel_showcase_compatibility_test.gd"
call :run "Showcase source channel compatibility with collision" --headless --path "%DEMO%" --script "res://showcase/tests/channel_showcase_compatibility_test.gd" -- --collision
call :run "Showcase channel travel and dry landing" --headless --path "%DEMO%" --script "res://showcase/tests/channel_showcase_travel_test.gd"
call :run "Ordinary showcase smoke and rebuild" --headless --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd"
call :run "Menu, travel, radius and display smoke" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-demo-menu-check
call :run "Ecosystem preset install and restore smoke" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-ecosystems --accretion-u4-ecosystems-check
call :run "Mixed ecosystem install and restore smoke" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-ecosystems --accretion-u4-mixed-check

echo.
echo Running renderer-backed correctness checks. A display and the configured renderer are required.
call :run "Standalone ocean render test" --path "%DEMO%" --script "res://showcase/tests/ocean_render_test.gd"
call :run "Native ocean renderer" --path "%DEMO%" --script "res://showcase/tests/ocean_native_renderer_test.gd"
call :run "Profile-owned ocean rendering" --path "%DEMO%" --script "res://showcase/tests/profile_ocean_render_test.gd"
call :run "Water CPU-GPU displacement agreement" --path "%DEMO%" --script "res://showcase/tests/water_render_test.gd"
call :run "100-box buoyancy field and walking view" --path "%DEMO%" --script "res://showcase/tests/buoyancy_field_test.gd"
call :run "Terrain material render regression" --path "%DEMO%" --script "res://showcase/tests/terrain_material_test.gd"
call :run "Orbital biome border reconstruction" --path "%DEMO%" --script "res://showcase/tests/biome_filter_render_test.gd"
call :run "Scatter visibility render regression" --path "%DEMO%" --script "res://showcase/tests/scatter_visibility_render_test.gd"
call :run "Large-world patch rendering" --path "%DEMO%" --script "res://showcase/tests/large_world_patch_render_test.gd"
call :run "Published channel renderer" --path "%DEMO%" --script "res://showcase/tests/channel_render_test.gd"
call :run "Published channel renderer with automatic head" --path "%DEMO%" --script "res://showcase/tests/channel_render_test.gd" -- --auto-head
call :run "Showcase source channel rendering" --path "%DEMO%" --script "res://showcase/tests/channel_showcase_compatibility_test.gd" -- --render
call :run "Showcase channel travel rendering" --path "%DEMO%" --script "res://showcase/tests/channel_showcase_travel_test.gd" -- --render
call :run "Inland basin preview, water and buoyancy" --path "%DEMO%" --script "res://showcase/tests/inland_preview_test.gd"
call :run "Inland preview budget retry" --path "%DEMO%" --script "res://showcase/tests/inland_preview_test.gd" -- --retry-check
call :run "Inland preview requested before publication" --path "%DEMO%" --script "res://showcase/tests/inland_preview_test.gd" -- --early-check
call :run "Rendered showcase smoke and rebuild" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd"

if /i "%MODE%"=="CORE" goto :complete_core

echo.
echo Running long rendered U0/U3/U4 benchmark and traversal scenarios.
echo These cases can take tens of minutes, generate user:// reports/screenshots, and include high-memory workloads.
call :run "U0 three-view baseline" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u0-baseline
call :run "U3 five-material comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-benchmark
call :run "U3 multi-location material comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-views
call :run "U3 land, forest and mountain material comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-land-reference
call :run "U3 coast and face-edge reference views" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-reference
call :run "U3 grassland reference view" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-grass-reference
call :run "U3 physical face-seam walk" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-seam-walk
call :run "U4 authored scatter capacity comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-scatter-benchmark
call :run "U4 10/50 clumps-per-square-metre stress cases" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-grass-benchmark %GRASS_TIER_ARG%
call :run "U4 brush, forest and boulder stress cases" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-target-benchmarks
call :run "U4 dense scatter/source rebuild overlap" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-dense-overlap
call :run "U4 mixed 60-second physical walk and rebuild" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-mixed-benchmark
call :run "U4 profiled mixed walk with temporary grass render controls" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-mixed-benchmark --accretion-u4-hitch-profile --accretion-u4-grass-render-controls
call :run "Extended staged streaming route" --headless --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-streaming-route
call :run "Extended physical seam and corner walk" --headless --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-seam-walk
call :run "Showcase long-ray edge stations" --headless --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-long-rays
call :run "Long showcase channel compatibility" --headless --path "%DEMO%" --script "res://showcase/tests/channel_showcase_compatibility_test.gd" -- --long
call :run "Ocean reference benchmark" --path "%DEMO%" --script "res://showcase/tests/ocean_reference_benchmark.gd"

goto :complete_full

:build
set "RUN_NAME=%~1"
call :next_log
echo.
echo ----- %RUN_NAME% -----
%REPORT_TOOL% -Action Run -RunDir "%RUN_DIR%" -Name "%RUN_NAME%" -Log "%STEP_LOG%" -Command "%~2"
set "RESULT=%ERRORLEVEL%"
call :note_result
exit /b %RESULT%

:run
set "RUN_NAME=%~1"
shift
call :next_log
echo.
echo ----- %RUN_NAME% -----
set "STEP_START=0"
for /f "usebackq delims=" %%S in (`%REPORT_TOOL% -Action Now`) do set "STEP_START=%%S"
"%GODOT%" --log-file "%STEP_LOG%" %1 %2 %3 %4 %5 %6 %7 %8 %9
set "RESULT=%ERRORLEVEL%"
%REPORT_TOOL% -Action Record -RunDir "%RUN_DIR%" -Name "%RUN_NAME%" -Log "%STEP_LOG%" -ExitCode %RESULT% -StartMs %STEP_START%
call :note_result
if not "%RESULT%"=="0" echo Continuing with the remaining steps.
exit /b %RESULT%

:note_result
if "%RESULT%"=="0" exit /b 0
set /a FAILURES+=1
echo FAILED (%RESULT%): %RUN_NAME%
exit /b 0

:next_log
set /a STEP+=1
set "STEP_ID=00%STEP%"
set "STEP_LOG=%RUN_DIR%\step_%STEP_ID:~-3%.log"
exit /b 0

:finalize
%REPORT_TOOL% -Action Finalize -RunDir "%RUN_DIR%" -Report "%REPORT%" -Mode "%MODE%" -Options "%REPORT_OPTIONS%" -ExitCode %~1 -Aborted %~2 -Engine "%ENGINE_DIR%" -Demo "%DEMO%"
exit /b 0

:complete_core
if not "%FAILURES%"=="0" goto :failed
call :finalize 0 0
echo.
echo CORE validation passed. Long performance benchmarks were skipped.
echo Summary report: "%REPORT%"
exit /b 0

:complete_full
if not "%FAILURES%"=="0" goto :failed
call :finalize 0 0
echo.
echo FULL validation passed. Benchmark reports are listed in the summary report.
echo Summary report: "%REPORT%"
exit /b 0

:failed
call :finalize 1 0
echo.
echo %MODE% validation FAILED: %FAILURES% step(s) failed; all remaining steps were still run.
echo Failed steps and their key log lines are listed in the summary report.
echo Summary report: "%REPORT%"
exit /b 1

:aborted
if "%RESULT%"=="0" set "RESULT=1"
call :finalize %RESULT% 1
echo.
echo Validation aborted (exit code %RESULT%): the double-precision editor is unavailable, so the demo tests were not run.
echo Summary report: "%REPORT%"
exit /b %RESULT%

:help
echo Usage: %~nx0 [/core^|/full] [/grass-low]
echo.
echo No argument or /full runs both precision native builds/tests, the double editor build,
echo deterministic and rendered demo regressions, then the documented long U0/U3/U4
echo benchmarks and extended streaming routes. This can take tens of minutes.
echo /core runs the same builds and core regressions but skips the long benchmark matrix.
echo /grass-low explicitly selects the reduced grass rendering tier; the 60 FPS gate remains strict.
echo Other performance workloads retain their reference settings and can still fail on slower hardware.
echo.
echo A failed test or benchmark is recorded and the remaining steps still run; the exit code is
echo non-zero if any step failed. Only a failed double-precision editor build aborts the run.
echo.
echo Each run writes regression_reports\regression_report_YYYY-MM-DD_HH-mm-ss.md beside this
echo script, plus per-step logs in regression_reports\YYYY-MM-DD_HH-mm-ss\.
exit /b 0
