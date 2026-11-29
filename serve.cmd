@echo off
rem Syncs every package to Studio with Rojo: processes each one, then watches them all and serves serve.project.json.
setlocal
cd /d "%~dp0"

for %%L in (core schemas engine videstate) do (
    if exist "libs\%%L\dist" rmdir /s /q "libs\%%L\dist"
    if exist "libs\%%L\.larvaeuild-cache.json" del /q "libs\%%L\.larvaeuild-cache.json"
    pushd "libs\%%L"
    call larvae process
    if errorlevel 1 (
        echo [serve] larvae process failed in %%L. Fix the error above and run again.
        popd
        pause
        exit /b 1
    )
    popd
)

rem The Luau LSP in the editor reads sourcemap.json in the repo root, and misses new files until it is rebuilt.
rojo sourcemap default.project.json --output sourcemap.json
if errorlevel 1 (
    echo [serve] rojo sourcemap failed. Fix the error above and run again.
    pause
    exit /b 1
)
start "" /b rojo sourcemap default.project.json --output sourcemap.json --watch

rem One Larvae watcher for each package, which rewrites its dist folder as the source changes.
for %%L in (core schemas engine videstate) do (
    pushd "libs\%%L"
    start "" /b larvae process --watch
    popd
)

rem Let the watchers finish their first pass before Rojo starts reading dist.
%SystemRoot%\System32\ping.exe -n 3 127.0.0.1 >nul

rojo serve serve.project.json

rem The watchers share this window, so closing the window (or Ctrl-C) stops them too. Stay open so a Rojo error stays readable.
echo [serve] Rojo stopped. Close this window to stop the Larvae watchers.
pause
