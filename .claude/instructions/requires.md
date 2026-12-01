# Requires

- Modules inside a package's `src/` require each other relatively, never through an alias. In a normal file use `./Sibling` and `../Parent`. In an `init.luau`, `./` and `../` are relative to the folder's own parent, so reach its children with `@self/Child`.
- Dependencies are required relatively too, through the `packages/` folder of the package: `require("../packages/roblox/Vide")`, with one `../` per folder level. Never use the `@packages` or `@luau-packages` aliases in `src/`. The other VideState packages are `Core`, `Schemas`, and `Engine` in `packages/roblox/`.
- Why: `embr` gives an installed package its own link files at `packages/roblox/<Dep>.luau` and `packages/luau/<Dep>.luau` inside the package's folder, so the relative paths resolve after install. An alias needs a `.luaurc` or `.config.luau`, which a package cannot ship, and Roblox does not read them at runtime. This overrides the global preference for alias requires.
- An `init.luau` cannot reach `packages/` with a relative path, because its `./` is the folder's parent. Require the package from a normal module and use that: the engine has `Dependencies.luau`, and the `videstate` package has `Types.luau` and `Api.luau`.
- A type that a link file re-exports is reached through the module itself (`Core.Group<T>`), not through a field of a table, so a package that wants a type from another has to export it by name from its `init.luau`.
- Only core's `internal` table reaches inside another package, and the engine is its only user.
- The aliases in each package's `.luaurc` are still used by `tests/` and the tools, such as `@VideState`, `@packages/Vide`, and `@Lest`. An alias must have the same name as its Rojo node (`VideStateEngine`), or the bundler reads the raw source.
- To check what consumers get, publish with `embr publish --local`, install it with `embr add videstate` in an empty folder, and confirm that every require in the installed package points at a file that exists.
