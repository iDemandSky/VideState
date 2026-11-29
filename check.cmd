@echo off
rem Checks every package in dependency order: install, larvae check and lint, build the test place, run the tests, and publish the package to the local registry so the next one installs it.
setlocal enabledelayedexpansion
cd /d "%~dp0"

for %%L in (core schemas engine videstate) do (
    echo == %%L
    pushd "libs\%%L"
    if not exist .lest mkdir .lest

    set "LINT=src tests"
    if "%%L"=="videstate" set "LINT=src tests stories"

    call embr install || goto :failed
    call larvae check || goto :failed
    call larvae lint !LINT! || goto :failed
    call larvae process || goto :failed
    call rojo build .larvae/build.project.json -o ".lest/%%L-tests.rbxlx" || goto :failed
    call lest || goto :failed
    if not "%%L"=="videstate" call embr publish --local || goto :failed
    popd
)

echo All packages passed.
exit /b 0

:failed
echo [check] A step failed in the package above. Fix it and run again.
exit /b 1
