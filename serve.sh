#!/usr/bin/env sh
# Syncs the project to Studio with Rojo. The same steps as serve.cmd, for macOS and Linux.
cd "$(dirname "$0")" || exit 1

# Clean full build, so every start begins from fresh output.
rm -rf dist
rm -f .larvae/build-cache.json

if ! larvae process; then
    echo "[serve] larvae process failed. Fix the error above and run again."
    exit 1
fi

# The Luau LSP in the editor reads sourcemap.json in the repo root, and misses new files until it is rebuilt.
if ! rojo sourcemap default.project.json --output sourcemap.json; then
    echo "[serve] rojo sourcemap failed. Fix the error above and run again."
    exit 1
fi

rojo sourcemap default.project.json --output sourcemap.json --watch &
sourcemap_pid=$!

# The watcher rewrites .larvae/build.project.json when it starts, and Rojo can miss changes if the project file is
# deleted while it runs. So remove the file, start the watcher in the background, and start Rojo only once the file
# is back.
rm -f .larvae/build.project.json
larvae process --watch &
larvae_pid=$!

trap 'kill "$sourcemap_pid" "$larvae_pid" 2>/dev/null' EXIT INT TERM

waited=0
while [ ! -f .larvae/build.project.json ]; do
    if [ "$waited" -ge 30 ]; then
        echo "[serve] The larvae watcher did not write .larvae/build.project.json within 30 seconds. Check the output above."
        exit 1
    fi
    sleep 1
    waited=$((waited + 1))
done

# Let the watcher finish writing the file.
sleep 1

rojo serve .larvae/build.project.json
echo "[serve] Rojo stopped."
