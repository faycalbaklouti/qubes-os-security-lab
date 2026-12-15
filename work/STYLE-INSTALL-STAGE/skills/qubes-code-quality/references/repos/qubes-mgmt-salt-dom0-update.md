# qubes-mgmt-salt-dom0-update

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Python, Salt |
| Test | clear the cache and `sync_all`, then `sudo qubesctl --dom0-only pkg.list_upgrades` |
| Lint | none in CI (`shellcheck -x -e SC1117 update/dnf-cleancache update/dnf-makecache update/dsa-6607-update` locally) |
| Reuse | `_call_yum(args, ...)` (no shell) and `_sanitize_output(output)`; keep the upstream `yumpkg.py` code and the `# QUBES-DOM0` markers |
| Fixtures | none |

## 1. What it is

Dom0 Salt `pkg` execution module (`_modules/qubes_dom0_update.py`, virtualname `pkg`) and the `update.qubes-dom0` / `update.qubes-vm` Salt states used to update dom0 (via `qubes-dom0-update`) and Linux templates/standalones (Fedora/Debian). `_modules/qubes_dom0_update.py` is a Qubes-adapted fork of upstream Salt's `yumpkg.py`, with every Qubes divergence marked `# QUBES-DOM0`.

## 2. Code style

- Languages: Python 3 (`_modules/qubes_dom0_update.py`, 3,664 lines), Salt SLS/top (`update/qubes-{dom0,vm}.sls`, `tests/tests.{sls,top}`, `etc/salt/minion.d/formula-update.conf`), shell scripts (`update/dnf-cleancache`, `update/dnf-makecache` in POSIX `#!/bin/sh --`; `update/dsa-6607-update` in `#!/bin/bash` with `set -eu -o pipefail`).
- Formatting: **no `.pylintrc`** or formatter config in repo; CI runs no linter. Unlike every other Salt repo, `_modules/qubes_dom0_update.py` uses **double quotes** (753 double vs 51 single) and f-strings (37 vs 17 `.format()`) because it tracks upstream Salt's Black-formatted `yumpkg.py` (91 lines > 80, max 112). Keep upstream sections untouched and mark every Qubes-specific edit with `# QUBES-DOM0` (29 markers across the file, e.g. `:61, :74, :218, :544, :1822, :2110`).
- Stateful shell scripts (`update/*.sls` + `update/{dnf-*,dsa-6607-update}`):
  - Scripts called with `cmd.script` + `stateful: True` emit Salt stateful output on stdout (`changed=no comment="..."` or `result=True comment='...'`, `update/dnf-makecache:7-9`, `update/dsa-6607-update:10-13`).
  - Use `file.replace` rather than `file.managed` when patching distro/Qubes config files in place so user edits and future package updates are preserved (`update/qubes-dom0.sls:4`, `update/qubes-vm.sls:31`).
- Errors & logging: raise `CommandExecutionError` (21 sites) or `SaltInvocationError` (18 sites); log via `log = logging.getLogger(__name__)` with `%s` lazy formatting.
- Untrusted input & helpers to reuse (critical UpdateVM -> dom0 trust boundary):
  - Always invoke `qubes-dom0-update` or `dnf` through `_call_yum(args, qubes_dom0_update=..., **kwargs)` (`:203-226`), which enforces `python_shell=False` and runs `_sanitize_output()` on both `stdout` and `stderr`.
  - `_sanitize_output(output)` (`:186-201`) strips known ANSI color prefixes/suffixes, caps output at 300,000 chars (raised from 3,000 in `a8453160`), and replaces non-`string.printable` characters with `_`.
  - `_yum_pkginfo(output)` (`:228-277`) validates every parsed token from UpdateVM output with `re.fullmatch` against `__NAME_PATTERN`, `__VERSION_PATTERN` (including optional epoch and `^`/`~`/`+`, commits `3966a964`, `507e2cc9`), and `__REPOID_PATTERN` (`:62-66`), skipping malformed entries.

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): builds only (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`). No automated tests or linters run in CI.
- Manual checks:
  ```sh
  shellcheck -x -e SC1117 update/dnf-cleancache update/dnf-makecache update/dsa-6607-update
  ```
- Live dom0 / template verification:
  ```sh
  sudo qubesctl saltutil.clear_cache
  sudo qubesctl saltutil.sync_all refresh=true
  sudo qubesctl --dom0-only pkg.list_upgrades
  sudo qubesctl --dom0-only state.sls update.qubes-dom0 test=True
  sudo qubesctl --skip-dom0 --targets=<test-template> --show-output state.sls update.qubes-vm test=True
  ```
- Repo test state: `tests/tests.sls` (`#!yamlscript` installing `git` via `pkg.installed`).

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM only (`rpm_spec/qubes-mgmt-salt-dom0-update-dom0.spec.in`, requires `qubes-core-dom0-linux >= 4.1.9`). `debian.dom0/` is legacy/unused (changelog frozen at `3.0.0-1` from 2015).
- Build system: `Makefile` includes generated `Makefile.vars` (`FORMULA`: `formula-files: update`, `test-formula-files: README.rst LICENSE tests`) and `Makefile.install`, plus `install-custom::` copying `_modules` to `/srv/salt/_modules` and `etc` to `/etc`.
- Manifests: `rpm_spec/qubes-mgmt-salt-dom0-update-dom0.spec.in:37-56` lists every file under `/srv/salt/_modules/` and `/srv/formulas/base/update-formula/update/` explicitly (including helper scripts like `dsa-6607-update`). Any new update script or `.sls` must be added to `%files`.
- Versions: `version` (`4.3.6`) and `FORMULA` (`version:`) are bumped only by `marmarek` (`320420b`, `0d17a83`). Do not bump them in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 8 commits (0 excluded; 3 version bumps, 5 code/script fixes; 0 merges), all by Marek Marczykowski-Górecki. All-time: 123 non-merge commits.
- Subject length: median 29.5 chars, p90 57.2, max 60 (non-version: median 39, p90 58.4). 0/8 end with a period.
- Prefixes: 1/8 (12.5%) prefixed (`vmupdate:`); otherwise plain capitalized imperatives (`Raise output length limit`, `Fix parsing versions in dnf output`, `Add more characters allowed in versions`).
- Bodies & trailers: 5/8 (62.5%) have short why-bodies; issue refs use `Fixes QubesOS/qubes-issues#N` (1) or bare `QubesOS/qubes-issues#N` (3); 0 `Signed-off-by`; 8/8 GPG-signed; median 1.5 files/commit.

## 6. PR descriptions

- Human merged PRs (`n=32`; 0 excluded): median **8.5** visible words, p75 **22.5**, max 82; 8/32 have empty bodies (non-empty median **14.0**, p75 **25.5**).
- Structure: 0/32 use headings or `<details>` folds, 1/32 uses bullets, 20/32 reference `QubesOS/qubes-issues#N` (10 with `Fixes`/`Fix:`). Multi-commit PRs often just write *"See individual commits for details"* + `Fixes ...`.
- Real examples:
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/33 (9w, `marmarek`): *"See individual commits for details"* + `Fixes QubesOS/qubes-issues#11305`.
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/30 (13w, `ben-grande`): *"Avoid qubes-dom0-update treating the setopt value as a command to dnf."*
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/22 (25w, `DemiMarie`): *"cmd.run is for short commands, not long scripts. Use cmd.script instead"*
- Closed-unmerged (`n=1`): #4 (obsolete Buster workaround after templates were rebuilt).

## 7. What reviewers ask for

Primary reviewers: `marmarek` (29 comments/reviews), `HW42` (10), `DemiMarie` (4). Recurring themes:
- **Upstream sync discipline:** keep diffs against Salt's `yumpkg.py` minimal — *"keep the changes to absolutely minimum ... mark qubes-specific changes with 'QUBES-DOM0' comment"* (https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/14); record the exact upstream commit SHA when syncing (https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/28).
- **Salt state vs module boundaries:** do not duplicate `salt.states.pkg` logic inside `_modules/qubes_dom0_update.py`, and verify exact `refresh` / `--clean` / `rtag` interactions (https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/14).
- **Shell & SLS hygiene:** prefer `cmd.script` over multiline `cmd.run` (https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/22), justify `stateful: True` scripts vs plain commands (https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/12), and check already-patched idempotency and failure paths in apt/dnf hotfix scripts (https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/3, https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/17).
- **Rejection / rework signals:** removing upstream compatibility code in `qubes_dom0_update.py`, omitting `# QUBES-DOM0` markers, or untested `--clean`/cache behavior (remember to clear Salt cache before retesting, https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/pull/21).

## 8. Avoid

- Do not parse or display raw `qubes-dom0-update` stdout/stderr without `_sanitize_output()` and the `__*_PATTERN` allowlist regexes (`_modules/qubes_dom0_update.py:62-66, 186-201`).
- Do not diverge from upstream Salt's `yumpkg.py` without `# QUBES-DOM0` comments — future Salt rebases search for `QUBES-DOM0` (`:75`).
- Do not use `file.managed` on user-modifiable repo/RPC files like `/etc/yum.repos.d/*.repo` or `/etc/qubes-rpc/qubes.UpdatesProxy`; use `file.replace`.
- Do not add a script under `update/` without listing it in `rpm_spec/qubes-mgmt-salt-dom0-update-dom0.spec.in` `%files`.
- Do not edit stale `debian.dom0/` or bump `version`/`FORMULA` in PRs.

## 9. Sources

- Commit read: `320420b88ee3da50b62e37408c65cb2aa8135a1b` (`main`, https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/commit/320420b88ee3da50b62e37408c65cb2aa8135a1b).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`r4.3/gitlab-{base,host}.yml`, commit `47b178b862`).
