@echo off
rem Syncs the package to Studio with Rojo: processes it, then watches it and serves serve.project.json.
setlocal
cd /d "%~dp0"

rem Clean full build, so every start begins from fresh output.
if exist "libs\videstate\dist" rmdir /s /q "libs\videstate\dist"
if exist "libs\videstate\.larvae\build-cache.json" del /q "libs\videstate\.larvae\build-cache.json"

pushd "libs\videstate"
call larvae process
if errorlevel 1 (
    echo [serve] larvae process failed. Fix the error above and run again.
    popd
    pause
    exit /b 1
)
popd

rem The Luau LSP in the editor reads sourcemap.json in the repo root, and misses new files until it is rebuilt.
rojo sourcemap default.project.json --output sourcemap.json
if errorlevel 1 (
    echo [serve] rojo sourcemap failed. Fix the error above and run again.
    pause
    exit /b 1
)
start "" /b rojo sourcemap default.project.json --output sourcemap.json --watch

rem The Larvae watcher rewrites the dist folder as the source changes.
pushd "libs\videstate"
start "" /b larvae process --watch
popd

rem Let the watcher finish its first pass before Rojo starts reading dist.
%SystemRoot%\System32\ping.exe -n 3 127.0.0.1 >nul

rojo serve serve.project.json

rem The watchers share this window, so closing the window (or Ctrl-C) stops them too. Stay open so a Rojo error stays readable.
echo [serve] Rojo stopped. Close this window to stop the Larvae watcher.
pause
