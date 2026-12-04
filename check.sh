#!/usr/bin/env sh
# Checks the package: install, larvae check and lint, build the test place, and run the tests.
cd "$(dirname "$0")/libs/videstate" || exit 1
mkdir -p .lest

embr install || exit 1
larvae check || exit 1
larvae lint src tests stories || exit 1
larvae process || exit 1
rojo build .larvae/build.project.json -o .lest/videstate-tests.rbxlx || exit 1
lest || exit 1

echo "The package passed."
