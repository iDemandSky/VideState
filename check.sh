#!/usr/bin/env sh
# Checks every package in dependency order: install, larvae check and lint, build the test place, run the tests, and publish the package to the local registry so the next one installs it.
cd "$(dirname "$0")" || exit 1

for lib in core schemas engine videstate; do
    echo "== $lib"
    cd "libs/$lib" || exit 1
    mkdir -p .lest

    lint_paths="src tests"
    if [ "$lib" = "videstate" ]; then
        lint_paths="src tests stories"
    fi

    embr install || exit 1
    larvae check || exit 1
    larvae lint $lint_paths || exit 1
    larvae process || exit 1
    rojo build .larvae/build.project.json -o ".lest/$lib-tests.rbxlx" || exit 1
    lest || exit 1

    if [ "$lib" != "videstate" ]; then
        embr publish --local || exit 1
    fi

    cd ../.. || exit 1
done

echo "All packages passed."
