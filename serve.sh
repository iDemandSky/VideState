#!/usr/bin/env sh
# Syncs the package to Studio with Rojo. The same steps as serve.cmd, for macOS and Linux.
cd "$(dirname "$0")" || exit 1

# Clean full build, so every start begins from fresh output.
rm -rf libs/videstate/dist
rm -f libs/videstate/.larvae/build-cache.json

if ! (cd libs/videstate && larvae process); then
    echo "[serve] larvae process failed. Fix the error above and run again."
    exit 1
fi

# The Luau LSP in the editor reads sourcemap.json in the repo root, and misses new files until it is rebuilt.
if ! rojo sourcemap default.project.json --output sourcemap.json; then
    echo "[serve] rojo sourcemap failed. Fix the error above and run again."
    exit 1
fi

rojo sourcemap default.project.json --output sourcemap.json --watch &
pids="$!"

# The Larvae watcher rewrites the dist folder as the source changes.
(cd libs/videstate && larvae process --watch) &
pids="$pids $!"

trap 'kill $pids 2>/dev/null' EXIT INT TERM

# Let the watcher finish its first pass before Rojo starts reading dist.
sleep 2

rojo serve serve.project.json

# The watchers share this terminal, so closing it (or Ctrl-C) stops them too.
echo "[serve] Rojo stopped."
