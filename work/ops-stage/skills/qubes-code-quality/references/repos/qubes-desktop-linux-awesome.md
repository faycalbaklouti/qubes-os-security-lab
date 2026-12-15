# qubes-desktop-linux-awesome

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | none; build with qubes-builderv2 and run an awesome session in dom0 (CI builds R4.2 only) |
| Lint | none in CI |
| Reuse | add a new function to `qubes.lua.in` instead of changing an existing one; `qvm-ls --raw-data` and standard `.menu` files |
| Fixtures | none |

Read at `8a1a7933c844` (main, 2024-08-18). PR data: 25 PRs (2017-01 to 2026-11). No commits since 2024-12-14; 7 human non-version commits in five years. Shared rules for the desktop packages: [[the desktop-environment notes](../families/desktop-ui.md#desktop-environments)](../families/desktop-ui.md#desktop-environments).

## 1. What it is

The Qubes build of the awesome window manager 4.3: the upstream tarball, six patches (vi as default editor, `dex` for XDG autostart, qube-coloured borders, qube names in titles, a Qubes menu, consistent tasklist labels) and the Lua module `qubes.lua.in`. RPM only. The repository is quiet: its last commit is the `version 4.3-15` bump of 2024-08.

## 2. Code style

- Changes to awesome itself are patches (`0001-...` to `0006-...`), applied with `%patch -P N -p1` (`awesome.spec.in:112-117`; "rpm: don't use obsolete %patchN").
- `qubes.lua.in` is part of users' `rc.lua` API: add a new function instead of changing an existing one, so configs keep working ("I'd very much prefer a new function name, to keep backwards compatibility", woju, [#3](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/3)).
- Reuse Qubes tools and standard menu files rather than custom code that must be ported to every release (`qvm-ls --raw-data`, `.menu` files, [#11](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/11)).

## 3. Tests and CI

`.gitlab-ci.yml` includes only the `r4.2` templates, so CI doesn't build this package for R4.3; build it yourself with qubes-builderv2 for the release you target and run an awesome session in dom0. Build breakage gets fixed or the target disabled on purpose ([#15](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/15), [#17](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/17)).

## 4. Packaging

- `version` 4.3, `rel` 15; the tarball comes from the awesome-releases repository and is checked against `awesome-4.3.tar.xz.sha512`.
- Keep the epoch and subpackage relations consistent ("nothing provides awesome = 3.5.9-6.fc32", [#17](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/17)).
- No Debian packaging (`.qubesbuilder` lists RPM builds only).

## 5. Commits

Five years: 7 human non-version commits, subject median 32, p90 39 characters; 4 prefixed (`rpm:`, `ci:`, `.qubesbuilder:`, `Makefile:`); 2 have a body. Authors: fepitre 4, marmarek 2, one contributor.

## 6. PR descriptions

18 merged human PRs: median 6 visible words, p75 42, p90 85; one references an issue by keyword, 17% are empty.
- [#21](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/21) (contributor, 16 words): "Leftover menu files from removed VMs cause a nil path which will crash awesome."
- [#24](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/24) (contributor, 6 words): just the two issue references.

Closed without merge (6 human PRs): an upstream version bump without a stated reason ([#10](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/10)), an API-breaking menu change ([#3](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/3)), a change superseded by a maintainer commit ([#16](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/16)).

## 7. What reviewers ask for

marmarek (13 comments), woju (3, in 2017-2018), fepitre (1): a reason for upstream bumps ("I don't see the reason to bump it to 4.2", [#10](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/10)), backward compatibility ([#3](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/3)), reuse of Qubes tools ([#11](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/11)), justified extra dependencies ([#18](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/18)), packaging correctness ([#17](https://github.com/QubesOS/qubes-desktop-linux-awesome/pull/17)).

## 8. Avoid

- Changing existing `qubes.lua` function signatures.
- Upstream version bumps without a user-facing reason.
- Assuming CI covers R4.3.

## 9. Sources

Commit `8a1a7933c844`; `awesome.spec.in`, `qubes.lua.in`, `Makefile`, `.qubesbuilder`, `.gitlab-ci.yml`, `README.md`. Data: the GitHub PR export the PR export (2026-12-14), `data/commit_norms_5y_quiet_repos.json`, `data/pr_stats.json`.
