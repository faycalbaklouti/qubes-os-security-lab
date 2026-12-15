# qubes-release-configs

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb --builder-conf R4.3/qubes-os-r4.3-templates-itl.yml config get-templates` (maintainer-run repository) |
| Lint | none in CI |
| Reuse | the existing per-release YAML layout |
| Fixtures | none |

Read at `0dac6e7` (main, 2026-11-19). Commits: 42 since 2024-12-14. PRs: 20 (2020-09 to 2026-08), of which 18 merged, all by maintainers except one.

## 1. What it is

The builder configurations of the official Qubes build servers, one file per release and package family: builderv2 YAML for `R4.2/`, `R4.3/` and `Rdevel/` (`qubes-os-r4.3-dom0.yml`, `-fedora.yml`, `-debian.yml`, `-archlinux.yml`, `-ubuntu.yml`, `-centos.yml`, `-templates-itl.yml`, `-templates-community.yml`, `-iso-online-testing.yml`), and builder v1 `.conf` files for R3.0 to R4.1. They decide what each server builds, where it publishes, and whose signed commands may trigger builds and uploads.

## 2. Code style

- Each YAML file opens with a one-line comment naming the server and release (`# Configuration for qubes build server: Qubes R4.3 - dom0 packages`) and includes the matching builderv2 example config by its path on the build server (`R4.3/qubes-os-r4.3-dom0.yml:1-4`). Add only what differs from that example config.
- Two-space YAML indentation; keep the layout of the file you edit (some files indent list items one space, `include:` in `R4.3/qubes-os-r4.3-dom0.yml:3-4`).
- Templates are entries with `dist`, `flavor`, `options` and `timeout` (`R4.3/qubes-os-r4.3-templates-itl.yml`); components that only provide build scripts carry `packages: False` and their `branch`.
- `github: maintainers:` lists who may trigger builds and moves to stable by signed command: a quoted full fingerprint, a `# name` comment above it, and `templates: _all_` or an explicit list (`R4.3/qubes-os-r4.3-templates-community.yml:132-154`). Adding a person is its own commit that says what it allows ("This allows triggering template build and moving them to stable.", commit `b28a512`).
- A new component also needs its `git` section with maintainers (marmarek on https://github.com/QubesOS/qubes-release-configs/pull/12). Branch names follow the project's convention: `main` for devel, `release4.3` for the R4.3 ISO (#20, commit `48b6ce4`).

## 3. Tests and CI

No CI in this repository. Check a change by loading it with builderv2 from a checkout whose example config path matches, for example:

    ./qb --builder-conf R4.3/qubes-os-r4.3-templates-itl.yml config get-templates
    ./qb --builder-conf R4.3/qubes-os-r4.3-dom0.yml config get-components -a branch

(`config get-var`, `get-components`, `get-distributions` and `get-templates` are in builderv2's `qubesbuilder/cli/cli_config.py:18-117`). The real test is the next build on the server, which only maintainers run.

## 4. Packaging

None. `Makefile.builder` is empty, and the files are read in place by the build servers.

## 5. Commits

| Measure | Value (42 commits) |
|---|---|
| Subject length, median / p90 | 35.5 / 56 characters |
| Release prefix | 79%: `R4.3:` 13, `R4.2:` 9, `devel:` 7, `R4.3, devel:` 2, `R4.2, R4.3:` 1 |
| Case after the prefix | lowercase 74% (`R4.3: add F45 templates`) |
| Body present | 83%, usually just the issue line; median 1 line |
| qubes-issues reference | 67%, always a bare `QubesOS/qubes-issues#N` line, never `Fixes` (the issue tracks a release task, not a bug) |
| Signed | 100% |
| Size, median | 1 file, 8 lines |

Authors: marmarek 38, fepitre 4. Commits go straight to `main`; there were 3 merges in two years.

## 6. PR descriptions

Merged PRs (18): median 0 visible words, p75 3, p90 13; 72% are empty and the title plus the commit carry the change. The one outside contribution, https://github.com/QubesOS/qubes-release-configs/pull/10, has 13 words: `Fixes QubesOS/qubes-issues#9043`, `Fixes b0a7e2f`, and one sentence on the effect. https://github.com/QubesOS/qubes-release-configs/pull/18 (17 words) shows the maintainers' form: why, the issue line, and the companion PR it needs. No PR was closed unmerged.

## 7. What reviewers ask for

marmarek gives all 9 reviews (6 approvals, 2 change requests).
- **Complete component entries.** "When adding components, I think this needs also basic `git` section, including maintainers." (https://github.com/QubesOS/qubes-release-configs/pull/12).
- **The right branch and key.** "This needs changing to the new key" and devel should use `main` (https://github.com/QubesOS/qubes-release-configs/pull/20); a missing `main` branch can be created and a bot keeps it in sync with `master` (#8).

## 8. Avoid

- Sending PRs here for anything but a fix to a build that is already wrong: what the servers build is the maintainers' release decision.
- Adding signing-key fingerprints or maintainers without a maintainer asking; that list grants trigger rights on the build servers.
- `Fixes` lines for release tasks; use the bare issue reference like the existing history.
- Duplicating settings that the included builderv2 example config already sets.

## 9. Sources

- Code at `0dac6e7`: `README.md`, `Makefile.builder`, `R4.3/qubes-os-r4.3-{dom0,templates-itl,templates-community}.yml`; builderv2 `qubesbuilder/cli/cli_config.py`.
- Threads: https://github.com/QubesOS/qubes-release-configs/pull/N for N = 8, 10, 12, 18, 20; commits `b28a512`, `48b6ce4`.
