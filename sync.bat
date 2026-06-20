@echo off
setlocal EnableDelayedExpansion

:: Sync the Godot repository with origin, including all submodules.
:: Run this file from: D:\dev\github\godot

set "repo_root=D:\dev\github\godot"

if not exist "%repo_root%\.git" (
    echo Error: Git repository root not found at %repo_root%
    exit /b 1
)

cd /d "%repo_root%" || (
    echo Error: Failed to change directory to %repo_root%
    exit /b 1
)

:: Pull latest changes from origin using rebase to keep local commits on top.
git pull --rebase -v origin
if errorlevel 1 (
    echo Error: git pull failed.
    exit /b 1
)

:: Update all submodules recursively, initializing missing ones.
git submodule update --init --recursive -v
if errorlevel 1 (
    echo Warning: git submodule update encountered issues. Check output above.
    exit /b 1
)

echo Repository and submodules are up to date.
