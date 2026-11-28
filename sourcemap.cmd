@echo off
rem Rebuilds sourcemap.json, which the Luau LSP in the editor reads. Run it after adding, moving, or removing a file.
rojo sourcemap default.project.json --output sourcemap.json
