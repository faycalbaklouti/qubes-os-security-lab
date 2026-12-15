# qubes-initial-setup

| | |
|---|---|
| Family | `installer` ([family guide](../families/installer.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c initial-setup -d host-fc41 package fetch prep build`, then a first-boot run on Qubes OS |
| Lint | none in CI |
| Reuse | the numbered patch queue in the spec |
| Fixtures | none |

## 1. What it is

RPM packaging and 6-patch queue for Fedora's `initial-setup` (`0.3.101`, `Release: @REL@%{?dist}`, no `Epoch`), the first-boot configuration runner built on Anaconda. Qubes patches move execution into `InitialSetupTask`, add a GUI `ProgressSpoke`, re-enable Anaconda addons (`org.fedoraproject.Anaconda.Addons.*`), switch VT before Weston, and probe multi-GPU DRM cards. See the [family guide](../families/installer.md) for shared RPM patch-wrapper rules.

## 2. Code style

- All 6 patches (`0001-*.patch` through `0006-*.patch`) are `git format-patch` diffs with no `Signed-off-by:` lines, touching upstream Python (`initial_setup/`), Glade 3.22 XML (`setup_progress.glade`), INI config (`data/10-initial-setup.conf`), and Bash (`scripts/run-gui-backend.guiweston`).
- Python patches follow upstream `initial-setup` / `pyanaconda` idioms: 4-space indent, `logging.getLogger("initial-setup")` (`0001-...:10`, `0002-...:35`), `pyanaconda` `Task`/`TaskQueue`/`DBusTask`/`StandaloneSpoke` APIs, `gtk_call_once` for UI thread updates (`0002-...:85-86`), and `pwd`/`grp` existence checks (`0003-...:75-88`).
- Shell patches (`0005`, `0006`) edit `scripts/run-gui-backend.guiweston` (Bash); quote variables (`chvt "${XDG_VTNR}"`, `0005-...:29`) and keep changes minimal.
- Source fetch (`Makefile:29-33`) downloads `initial-setup-@VERSION@.tar.gz` to `$@.UNTRUSTED` and verifies `sha512sum --status -c` against `initial-setup-0.3.101.tar.gz.sha512`.

## 3. Tests and CI

`.gitlab-ci.yml:1-5` includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml`. CI builds, installs, and repro-tests `initial-setup.spec` for `host-fc41`; no linter or test job runs in CI and the repo has no tests.

```
./qb -c initial-setup -d host-fc41 package fetch prep build
```

Verify patches locally by checking `%autosetup -p 1` applies cleanly on `initial-setup-0.3.101.tar.gz`, `python3 -m py_compile` / `shellcheck` on touched files, and live first-boot testing on Qubes OS R4.3 (Wayland/Weston GUI and TUI, plus OEM install if touching user/group checks).

## 4. Packaging

- RPM only (`initial-setup.spec.in:1-166`). `.qubesbuilder:1-8` builds `initial-setup.spec` for `host` (any dom0 version, `8fdd9aff`) from `ftp.qubes-os.org/distfiles/initial-setup-@VERSION@.tar.gz` verified by `.sha512`.
- Uses `@VERSION@` (`0.3.101`), `@REL@%{?dist}` (`9`), `@CHANGELOG@`, and `Patch1:`..`Patch6:` applied by `%autosetup -p 1` (`initial-setup.spec.in:19-24,143`). Unlike `qubes-anaconda`/`qubes-blivet`/`qubes-pykickstart`, this spec has no `Epoch: 1000`. X11 backend (`gui-xorg`) is disabled on Fedora (`%bcond x11` at line 2); Wayland (`gui-wayland-generic` + `weston`) is shipped.
- Only `marmarek` bumps `version` and `rel` (9/9 version/rel commits); PRs must not touch `version`, `rel`, or `%changelog`.

## 5. Commits

Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`, `main`): 1 commit total, 0 kept (`39eb86d0`, `Add README`, is by `hippalectryon-0` and excluded).

- All 21 kept non-merge commits (all by Marek Marczykowski-Górecki, last `2024-11-29`): subject median 26 chars, p90 36.0, range 13-48, 0 trailing periods.
- Prefixes: 1/21 (`ci: switch to R4.3`, 4.8%). Code commits use plain sentence-case imperative subjects (12/21); release bumps use lowercase `version 0.3.101-N` (8/21).
- Bodies and trailers: 9/21 have bodies (median 3 non-empty lines); trailers use `Fixes QubesOS/qubes-issues#N` (3/21) or bare `QubesOS/qubes-issues#N` (2/21). 1 revert commit (`0d7708cc`).
- Granularity: median 1 file per commit (2 files when adding a new `.patch` + `initial-setup.spec.in`).

## 6. PR descriptions

From 6 PRs in the dataset: 5 merged kept (all by `marmarek`), 0 closed unmerged kept, 1 excluded (`#6` by `hippalectryon-0`, `*AI-assisted*`).

- Visible words (5 merged kept): median 24, p75 30.0, range 3-36 (0 empty bodies).
- Structure: 1-2 plain sentences + issue link; 0/5 headings, 0/5 bullets, 0/5 folds, 0/5 code blocks; 5/5 link a `qubes-issues` ticket. `#1` defers detail to the patch header (`"See patch description for details."`) and links an openQA run in a comment.
- Examples:
  - https://github.com/QubesOS/qubes-initial-setup/pull/1 (36 words, maintainer): `"with OEM install, it's created in initial setup, and that step was always skipped"`.
  - https://github.com/QubesOS/qubes-initial-setup/pull/4 (24 words, maintainer): `"libseat >= 0.9.0 doesn't do that anymore"`.
  - https://github.com/QubesOS/qubes-initial-setup/pull/5 (22 words, maintainer): `"Do not assume the monitor is always connected to the first graphics card."`.
- Closed unmerged: none (0/6).

## 7. What reviewers ask for

Only 1 maintainer comment appears across the 5 kept PRs: live openQA verification of first-boot behavior (`"Indeed it fixes the issue"`, https://github.com/QubesOS/qubes-initial-setup/pull/1). Because all kept PRs are self-authored by `marmarek`, follow the shared RPM patch-wrapper review standards in the [family guide](../families/installer.md) (keep changes minimal, self-contained in the `.patch` header, and tested on real first-boot Wayland/TUI + OEM flows).

## 8. Avoid

- Adding Qubes-specific first-boot business logic here; that belongs in `qubes-anaconda-addon` (`README.md:3`).
- Re-enabling X11 (`%bcond x11`) on Fedora or breaking `org.fedoraproject.Anaconda.Addons.*` activation (`0004-Enable-addons.patch`).
- Bumping `version`, `rel`, or `%changelog` in a PR, or breaking sequential `PatchN:` numbering in `initial-setup.spec.in`.

## 9. Sources

- Commit read: `39eb86d01e9f5c08e67f7bdceee948d59e10ad89` (`main`, 2026-11-10)
- Links: https://github.com/QubesOS/qubes-initial-setup, https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`)
