@echo off
rem Checks the package: install, larvae check and lint, build the test place, and run the tests.
setlocal
cd /d "%~dp0libs\videstate"
if not exist .lest mkdir .lest

call embr install || goto :failed
call larvae check || goto :failed
call larvae lint src tests stories || goto :failed
call larvae process || goto :failed
call rojo build .larvae/build.project.json -o .lest/videstate-tests.rbxlx || goto :failed
call lest || goto :failed

echo The package passed.
exit /b 0

:failed
echo [check] A step failed. Fix it and run again.
exit /b 1
