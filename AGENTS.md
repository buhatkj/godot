# AGENTS.md

## Project Overview
THis is a custom fork of GODOT 4.7 with Zylann's voxel module added.
Additional voxel generation features have been added with a focus on generating whole planets in a semi-realistic manner.

## Tech Stack
-Godot 4.7
-C++
-GDScript

## How to Build
Use these bat scripts to build the project.  They also return errors and useful output.
From the directory: "D:\dev\github\godot"
"D:\dev\github\godot\build_and_test.bat" can be called to perform both a single and double precision build with unit tests enabled, and runs the tests.
"D:\dev\github\godot\build_double.bat" builds the double precision editor, this is the primary target for the project.
To fully qualify the build, both should be run, and all unit tests should pass.
Any performance or feature tests should be run against a double precision build.
You are always authorized to run these 2 batch scripts.

## Test Scripts
These are various test and certification scripts built as part of the creation of this project.  Some may return useful output.

& "D:\dev\github\godot\bin\godot.windows.editor.double.x86_64.exe" --headless --path "D:\dev\github\accretion-demo" --script "res://showcase/tests/showcase_smoke_test.gd" 2>&1 | Tee-Object -FilePath "$env:TEMP\accretion-smoke.log"

& "D:\dev\github\godot\bin\godot.windows.editor.double.x86_64.console.exe" --path "D:\dev\github\accretion-demo" --script "res://showcase/tests/terrain_material_test.gd"

& "D:\dev\github\godot\bin\godot.windows.editor.double.x86_64.console.exe" --headless --path "D:\dev\github\accretion-demo" --script "res://showcase/tests/terrain_shape_test.gd"

& "D:\dev\github\godot\bin\godot.windows.editor.double.x86_64.console.exe" --headless --path "D:\dev\github\accretion-demo" --script "res://showcase/tests/planet_profile_test.gd"

& "D:\dev\github\godot\bin\godot.windows.editor.double.x86_64.console.exe" --headless --path "D:\dev\github\accretion-demo" --script "res://showcase/tests/planet_creation_test.gd"

## What NOT to Do
Do not try to use scons manually.  The build bat scripts handle this nicely.
Do not push, pull, commit, rebase, reset, or really do anything with the git repo.  let me deal with that.
