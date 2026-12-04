# Releases

Release only when the user asks. Publishing, tags, and GitHub releases are never part of a normal commit.

## Package

There is one package, `idemandsky/videstate`, in `libs/videstate/`, tagged `v<version>` with a GitHub release whose notes are the entry of its `CHANGELOG.md`. `videstate/core`, `videstate/schemas`, and `videstate/engine` were merged into it in 0.9.1 and get no more releases. Once 0.9.1 is published, deprecate the three with `embr deprecate <name> "<reason>" --use idemandsky/videstate`, and never yank them, because `videstate` 0.7.0 to 0.9.0 depend on them. In the steps below, "the version" and "`ember.toml`" mean the ones in `libs/videstate/`.

## Before a release

- Pick the version. The project follows Semantic Versioning. Below 1.0.0, a minor version can contain breaking changes,
  so a new feature or a behavior change bumps the minor version and a fix or README-only change bumps the patch.
- Check that every version badge in `docs/` that says `Added in` or `Changed in` the next version matches
  the version you are about to set. The badges are written ahead of time, so they can disagree with `ember.toml`.
- Check what the package ships with `embr publish --dry-run`, run in `libs/videstate/`. `includes` in `ember.toml` lists the published files, and
  it ships raw `src/`. That only works while `src/` requires its dependencies with relative paths, as described in
  [requires.md](requires.md). Shipping `dist/` would not help, because Larvae rewrites the requires to
  `@game/ReplicatedStorage/...`, which does not exist in a consumer's game.
- Test the install with `embr publish --local` and a scratch project, as described in [requires.md](requires.md).
- Run every check in [larvae-checks.md](larvae-checks.md) and [testing.md](testing.md).
- Ask the user to record the benchmarks with `./bench.sh record` (`bench record` on Windows) on the commit being released, on the machine the earlier recordings were made on, and commit `benchmarks/<version>.json` with the release. Lest needs Studio, so it cannot run in the cloud. Compare it with the previous version's recording (`./bench.sh compare <previous>`) and put what moved in `docs/versions/performance.md`. See `benchmarks/README.md`.

## Keeping the version current

The user allowed Claude to update the version while a release is being developed, because it is necessary. Keep `version` in
`ember.toml` at the next version, and name the open changelog section `## [<version>] - Unreleased`, with the version in the
`Added in` badges matching. Change them whenever the next version changes, for example when a breaking change turns a patch
into a minor. This does not publish, tag, or push `main`.

## Steps

1. Check that `version` in `ember.toml` is the version being released.
2. In `CHANGELOG.md`, change `## [<version>] - Unreleased` to `## [<version>] - <YYYY-MM-DD>`. Do not add an empty
   `## [Unreleased]` section. The user does not want one, and the next version's section is created when its first change lands.
3. Commit as `chore: release <version>` on `dev`, then push it as described in [git.md](git.md).
4. Publish with `embr publish --notes <file with the changelog entry>`, which also mirrors the version to Wally and pesde (their logins are stored with `embr auth login --index wally` and `--index pesde`; if a mirror fails after Ember took the version, run `embr publish --mirrors-only`). Then tag `v<version>`, and create the GitHub release with the changelog entry as its notes.
5. Tell the user which version was released.

A published version is immutable. A README change only reaches the Ember page in a new version.

## Docs site

The docs site deploys from `main` only (`.github/workflows/deploy-docs.yml`). Changes on `dev` do not appear on the
site until `main` is updated.
