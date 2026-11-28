#!/usr/bin/env sh
# Rebuilds sourcemap.json, which the Luau LSP in the editor reads. Run it after adding, moving, or removing a file.
cd "$(dirname "$0")" || exit 1
rojo sourcemap default.project.json --output sourcemap.json
