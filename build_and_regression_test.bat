@echo off
setlocal

set "MODE=%~1"
if "%MODE%"=="" set "MODE=FULL"
if /i "%MODE%"=="/?" goto :help
if /i "%MODE%"=="/help" goto :help
if /i "%MODE%"=="/core" set "MODE=CORE"
if /i "%MODE%"=="/full" set "MODE=FULL"
if /i not "%MODE%"=="CORE" if /i not "%MODE%"=="FULL" (
	echo Usage: %~nx0 [/core^|/full]
	exit /b 2
)

for %%I in ("%~dp0..\accretion-demo") do set "DEMO=%%~fI"
set "GODOT=%~dp0bin\godot.windows.editor.double.x86_64.console.exe"

if not exist "%DEMO%\project.godot" (
	echo Error: Accretion demo project not found at "%DEMO%".
	exit /b 1
)

echo ============================================================
echo Accretion build and regression validation (%MODE%)
echo Engine: "%~dp0"
echo Demo:   "%DEMO%"
echo ============================================================

echo.
echo [1/2] Build both precisions and run the complete native unit suite.
call "%~dp0build_and_test.bat"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" goto :failed

echo.
echo [2/2] Build the primary double-precision editor.
call "%~dp0build_double.bat"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" goto :failed

if not exist "%GODOT%" (
	echo Error: Required console editor not found at "%GODOT%".
	exit /b 1
)

echo.
echo Running headless deterministic and lifecycle regressions.
call :run "Ocean math" --headless --path "%DEMO%" --script "res://showcase/tests/ocean_math_test.gd"
if errorlevel 1 goto :failed
call :run "Native water queries" --headless --path "%DEMO%" --script "res://showcase/tests/water_query_test.gd"
if errorlevel 1 goto :failed
call :run "Buoyant reference body" --headless --fixed-fps 60 --path "%DEMO%" --script "res://showcase/tests/buoyancy_test.gd"
if errorlevel 1 goto :failed
call :run "Buoyant boat-shaped reference body" --headless --fixed-fps 60 --path "%DEMO%" --script "res://showcase/tests/buoyancy_boat_test.gd"
if errorlevel 1 goto :failed
call :run "Planet creation" --headless --path "%DEMO%" --script "res://showcase/tests/planet_creation_test.gd"
if errorlevel 1 goto :failed
call :run "Building-site terrain and collision regression" --headless --path "%DEMO%" --script "res://showcase/tests/building_site_test.gd"
if errorlevel 1 goto :failed
call :run "Building-site ground-level travel" --headless --path "%DEMO%" --script "res://showcase/tests/building_site_travel_test.gd"
if errorlevel 1 goto :failed
call :run "Planet profiles" --headless --path "%DEMO%" --script "res://showcase/tests/planet_profile_test.gd"
if errorlevel 1 goto :failed
call :run "Profile-owned ocean" --headless --path "%DEMO%" --script "res://showcase/tests/profile_ocean_test.gd"
if errorlevel 1 goto :failed
call :run "Terrain shape baseline" --headless --path "%DEMO%" --script "res://showcase/tests/terrain_shape_test.gd"
if errorlevel 1 goto :failed
call :run "Isolated long-ray fixture" --headless --path "%DEMO%" --script "res://showcase/tests/long_ray_regression.gd"
if errorlevel 1 goto :failed
call :run "Terrain appearance benchmark self-test" --headless --path "%DEMO%" --script "res://showcase/tests/terrain_appearance_benchmark_test.gd"
if errorlevel 1 goto :failed
call :run "Scatter capacity benchmark self-test" --headless --path "%DEMO%" --script "res://showcase/tests/scatter_capacity_benchmark_test.gd"
if errorlevel 1 goto :failed
call :run "Ecosystem preset regression" --headless --path "%DEMO%" --script "res://showcase/tests/ecosystem_presets_test.gd"
if errorlevel 1 goto :failed
call :run "Demo menu regression" --headless --path "%DEMO%" --script "res://showcase/tests/demo_menu_test.gd"
if errorlevel 1 goto :failed
call :run "Mixed hitch profile self-test" --headless --path "%DEMO%" --script "res://showcase/tests/mixed_hitch_profile_test.gd"
if errorlevel 1 goto :failed
call :run "Ordinary showcase smoke and rebuild" --headless --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd"
if errorlevel 1 goto :failed
call :run "Menu, travel, radius and display smoke" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-demo-menu-check
if errorlevel 1 goto :failed
call :run "Ecosystem preset install and restore smoke" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-ecosystems --accretion-u4-ecosystems-check
if errorlevel 1 goto :failed
call :run "Mixed ecosystem install and restore smoke" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-ecosystems --accretion-u4-mixed-check
if errorlevel 1 goto :failed

echo.
echo Running renderer-backed correctness checks. A display and the configured renderer are required.
call :run "Standalone ocean render test" --path "%DEMO%" --script "res://showcase/tests/ocean_render_test.gd"
if errorlevel 1 goto :failed
call :run "Native ocean renderer" --path "%DEMO%" --script "res://showcase/tests/ocean_native_renderer_test.gd"
if errorlevel 1 goto :failed
call :run "Profile-owned ocean rendering" --path "%DEMO%" --script "res://showcase/tests/profile_ocean_render_test.gd"
if errorlevel 1 goto :failed
call :run "Water CPU-GPU displacement agreement" --path "%DEMO%" --script "res://showcase/tests/water_render_test.gd"
if errorlevel 1 goto :failed
call :run "100-box buoyancy field and walking view" --path "%DEMO%" --script "res://showcase/tests/buoyancy_field_test.gd"
if errorlevel 1 goto :failed
call :run "Terrain material render regression" --path "%DEMO%" --script "res://showcase/tests/terrain_material_test.gd"
if errorlevel 1 goto :failed
call :run "Orbital biome border reconstruction" --path "%DEMO%" --script "res://showcase/tests/biome_filter_render_test.gd"
if errorlevel 1 goto :failed
call :run "Scatter visibility render regression" --path "%DEMO%" --script "res://showcase/tests/scatter_visibility_render_test.gd"
if errorlevel 1 goto :failed
call :run "Rendered showcase smoke and rebuild" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd"
if errorlevel 1 goto :failed

if /i "%MODE%"=="CORE" goto :complete_core

echo.
echo Running long rendered U0/U3/U4 benchmark and traversal scenarios.
echo These cases can take tens of minutes, generate user:// reports/screenshots, and include high-memory workloads.
call :run "U0 three-view baseline" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u0-baseline
if errorlevel 1 goto :failed
call :run "U3 five-material comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-benchmark
if errorlevel 1 goto :failed
call :run "U3 multi-location material comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-views
if errorlevel 1 goto :failed
call :run "U3 land, forest and mountain material comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-land-reference
if errorlevel 1 goto :failed
call :run "U3 physical face-seam walk" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u3-seam-walk
if errorlevel 1 goto :failed
call :run "U4 authored scatter capacity comparison" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-scatter-benchmark
if errorlevel 1 goto :failed
call :run "U4 10/50 clumps-per-square-metre stress cases" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-grass-benchmark
if errorlevel 1 goto :failed
call :run "U4 brush, forest and boulder stress cases" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-target-benchmarks
if errorlevel 1 goto :failed
call :run "U4 dense scatter/source rebuild overlap" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-dense-overlap
if errorlevel 1 goto :failed
call :run "U4 mixed 60-second physical walk and rebuild" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-mixed-benchmark
if errorlevel 1 goto :failed
call :run "U4 profiled mixed walk with temporary grass render controls" --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-u4-mixed-benchmark --accretion-u4-hitch-profile --accretion-u4-grass-render-controls
if errorlevel 1 goto :failed
call :run "Extended staged streaming route" --headless --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-streaming-route
if errorlevel 1 goto :failed
call :run "Extended physical seam and corner walk" --headless --path "%DEMO%" --script "res://showcase/tests/showcase_smoke_test.gd" -- --accretion-seam-walk
if errorlevel 1 goto :failed

goto :complete_full

:run
set "RUN_NAME=%~1"
shift
echo.
echo ----- %RUN_NAME% -----
"%GODOT%" %1 %2 %3 %4 %5 %6 %7 %8 %9
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" echo FAILED (%RESULT%): %RUN_NAME%
exit /b %RESULT%

:complete_core
echo.
echo CORE validation passed. Long performance benchmarks were skipped.
exit /b 0

:complete_full
echo.
echo FULL validation passed. See the demo user:// folder and console output for benchmark reports.
exit /b 0

:failed
if "%RESULT%"=="0" set "RESULT=1"
echo.
echo Validation stopped on the first failure (exit code %RESULT%).
echo Fix or investigate that failure, then rerun the batch file.
exit /b %RESULT%

:help
echo Usage: %~nx0 [/core^|/full]
echo.
echo No argument or /full runs both precision native builds/tests, the double editor build,
echo deterministic and rendered demo regressions, then the documented long U0/U3/U4
echo benchmarks and extended streaming routes. This can take tens of minutes.
echo /core runs the same builds and core regressions but skips the long benchmark matrix.
exit /b 0
