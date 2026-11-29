#!/usr/bin/env sh
# Syncs every package to Studio with Rojo. The same steps as serve.cmd, for macOS and Linux.
cd "$(dirname "$0")" || exit 1

libs="core schemas engine videstate"

# Clean full build, so every start begins from fresh output.
for lib in $libs; do
    rm -rf "libs/$lib/dist"
    rm -f "libs/$lib/.larvae/build-cache.json"

    if ! (cd "libs/$lib" && larvae process); then
        echo "[serve] larvae process failed in $lib. Fix the error above and run again."
        exit 1
    fi
done

# The Luau LSP in the editor reads sourcemap.json in the repo root, and misses new files until it is rebuilt.
if ! rojo sourcemap default.project.json --output sourcemap.json; then
    echo "[serve] rojo sourcemap failed. Fix the error above and run again."
    exit 1
fi

rojo sourcemap default.project.json --output sourcemap.json --watch &
pids="$!"

# One Larvae watcher for each package, which rewrites its dist folder as the source changes.
for lib in $libs; do
    (cd "libs/$lib" && larvae process --watch) &
    pids="$pids $!"
done

trap 'kill $pids 2>/dev/null' EXIT INT TERM

# Let the watchers finish their first pass before Rojo starts reading dist.
sleep 2

rojo serve serve.project.json

# The watchers share this terminal, so closing it (or Ctrl-C) stops them too.
echo "[serve] Rojo stopped."
