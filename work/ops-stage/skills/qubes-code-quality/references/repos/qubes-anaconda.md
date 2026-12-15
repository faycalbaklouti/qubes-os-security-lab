# qubes-anaconda

| | |
|---|---|
| Family | `installer` ([family guide](../families/installer.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c anaconda -d host-fc41 package fetch prep build`, then an installer run (or `inst.updates=`) |
| Lint | none in CI (`python3 -m py_compile` on touched files) |
| Reuse | edit an existing Qubes patch in place to fix it; a new fix is the next numbered patch with its `PatchNNNN:` line |
| Fixtures | upstream unit tests, patched inside the patch when practical |

## 1. What it is

RPM packaging and patch queue for Fedora's Anaconda installer (`anaconda-41.35`, `Epoch: 1000`), customized for Qubes OS R4.3 dom0 installation. Alongside `anaconda.spec.in`, it carries 47 `git format-patch` patches, the Qubes profile (`qubesos.conf`), four `%post` kickstart scripts (`30-qubes-templates.ks` through `60-systemd-preset.ks`), and offline help placeholders. Upstream Anaconda code lives in `rhinstaller/anaconda`; this repository only stores Qubes packaging, patches, and profile/kickstart assets.

## 2. Code style

- Patch files are `git format-patch` diffs (`0001-*.patch` through `0047-*.patch`, 47/47), matching upstream Anaconda's Python 3 (4-space indent, PEP 8) and Glade/GTK 3 XML conventions; keep each patch's commit message self-contained because PR bodies often defer to it.
- Pure-Qubes files that do not exist upstream are kept as `SourceN:` files (`qubesos.conf`, `30-qubes-templates.ks`..`60-systemd-preset.ks`, `anaconda-{gui,tui}.json`, `QubesPlaceholder*.html`) rather than patches (`anaconda.spec.in:18-26`, `qubes-anaconda#1`). Note that `anaconda.spec.in:445` installs `Source1: qubesos.conf` over the copy added by `0001-profile-add-Qubes-OS.patch`; edit `qubesos.conf` directly, not `0001`.
- Logging in Qubes patches uses upstream Anaconda's module logger (`get_module_logger(__name__)`), often prefixed with `[Qubes OS]:` (`0019-...:82`, `0026-...:1018`).
- Security and untrusted-input boundaries enforced by the patch queue and profile: networking is disabled (`qubesos.conf:13-14,26,34,45`), pre-existing partitions are never mounted outside rescue mode (`0019-...:81-90`), `qubes` is a reserved username (`0012-...:106`), root SSH password login options are removed (`0018-...`), `inst.*` and `resume` boot arguments are stripped before writing dom0 GRUB config via `kernel_arguments.items_raw()` (`0034-...`, `0042-...:932-938`), system clock is checked against `/.buildstamp` (`0040-...:378-402`), and hardware virtualization features are checked via `xl info`/`xl dmesg` (`0038-...:645-669`).
- Source fetches in `Makefile:12-22` download to `$@.UNTRUSTED` and require `sha512sum --strict --status -c` before renaming.
- When fixing a bug introduced by an existing Qubes patch, maintainers edit that `.patch` file in place (`874f6c96`, `f64c3325`, `4edce693`); new fixes or upstream backports are appended as the next numbered patch and declared in `anaconda.spec.in` with 4-digit zero-padded `Patch00NN:`.

## 3. Tests and CI

`.gitlab-ci.yml:1-5` includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml` from `QubesOS/qubes-continuous-integration`. No `.lint`, `.shellcheck`, or unit-test job runs in CI; CI only builds, installs, and repro-tests the RPM for `host-fc41`:

```
./qb -c anaconda -d host-fc41 package fetch prep build
```

Verify patches locally by checking `%autosetup -p 1` applies cleanly against `anaconda-41.35.tar.bz2` (SHA-512 in `anaconda-41.35.tar.bz2.sha512`), running `python3 -m py_compile` on touched `.py` files, and testing in an installer environment or with `inst.updates=` on a live ISO (`qubes-anaconda#37`, `qubes-anaconda#33`).

## 4. Packaging

- RPM only (no `debian/` or `archlinux/`). `.qubesbuilder:1-8` builds `anaconda.spec` for `host` and verifies `anaconda-@VERSION@.tar.bz2` via `anaconda-@VERSION@.tar.bz2.sha512`.
- `anaconda.spec.in:3-6,561` uses `@VERSION@` (currently `41.35`), `@REL@%{?dist}` (currently `4`), `Epoch: 1000` (so Qubes RPMs outrank Fedora's), and `@CHANGELOG@`.
- Only maintainers (`marmarek`: 23, `fepitre`: 3) bump `version` and `rel` in separate `version 41.35-N` commits; PRs must not bump `version`, `rel`, or `%changelog` (`qubes-anaconda#37`).

## 5. Commits

Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`, default branch `main`): 17 non-merge commits total, 15 kept after excluding 2 commits from an AI-disclosed PR (`#40`, `c1e96c17`, `113b114d`).

- Subject length (15 kept): median 40 chars, p90 62.4, range 15-66 (last 100 commits: median 34, p90 56.1). Zero trailing periods.
- Prefixes: 0/15 since 2024-12-14 (17/100 historically: `spec:`, `ci:`, `welcome:`, `qubesos:`, `lvm:`). Plain imperative sentences are the norm, sentence-case (`10/15` uppercase; `5/15` lowercase are `version 41.35-N` bumps).
- Bodies and trailers: 7/15 have a body (43/100 historically, median 2 non-empty lines). Issue trailers use `Fixes QubesOS/qubes-issues#N` (2/15 kept; 10/100), `Closes QubesOS/qubes-issues#N` (1/15), or bare `QubesOS/qubes-issues#N` (1/15; 13/100). No `Signed-off-by:` in kept commits (0/15; 0/47 patches).
- Granularity: median 1 file per commit (1 file when editing an existing patch or bumping `rel`; 2 files when adding a new `.patch` + `anaconda.spec.in`). No fixup or revert commits.
- Authors (15 kept): Marek Marczykowski-Górecki (7), Rusty Bird (3), Ari Tsyganskiy (3), Frédéric Pierret (2).

## 6. PR descriptions

From 43 PRs in the dataset: 35 merged kept, 5 closed unmerged kept, 3 excluded (`#40` AI-disclosed, `#42` and `#43` from `faycalbaklouti`).

- Visible words (35 merged kept): median 13, p75 45.5, max 452 (5 empty bodies). Maintainers (`MEMBER`, n=27): median 6, p75 24.5. External contributors (n=8): median 91, p75 164.5.
- Structure: plain paragraphs; 0/35 use `<details>` folds, 1/35 uses headings (`#37`), 2/35 use bullets, 1/35 uses a code block (`#6`). 24/35 link an issue (`Fixes QubesOS/qubes-issues#N` or bare `QubesOS/qubes-issues#N`). Maintainers often point to the patch header (`See patch description for details`, `#28`).
- Examples:
  - https://github.com/QubesOS/qubes-anaconda/pull/41 (82 words, external): `"Might as well get this change in R4.3.3 too"` (practical user impact + forum credit).
  - https://github.com/QubesOS/qubes-anaconda/pull/35 (4 words, external): `"Fixes QubesOS/qubes-issues#10507"` (rationale lives in the patch commit message).
  - https://github.com/QubesOS/qubes-anaconda/pull/29 (23 words, maintainer): `"Console menu is less pretty, but booting system is more important"`.
- Closed unmerged (5 kept): 4 were superseded by a rebase/broader PR or WIP (`#3`, `#5`, `#17`, `#19`); 1 (`#7`) weakened Qubes' no-mount security invariant and was replaced by rescue-only `#9`.
- Counterexamples: `#42` (523 visible words + fold) and `#43` (467 visible words + fold) are ~35x the repo median.

## 7. What reviewers ask for

- Packaging vs patches: put Qubes-only files in `SourceN:` instead of large patches (`"keep it as a separate source file"`, https://github.com/QubesOS/qubes-anaconda/pull/1).
- Security boundaries: never mount or parse pre-existing disks outside rescue mode (`"*mounts* every single partition it finds"`, https://github.com/QubesOS/qubes-anaconda/pull/7); enforce `https` on source URLs (`"https"`, https://github.com/QubesOS/qubes-anaconda/pull/10).
- Regressions and UX parity: preserve `qubes_dom0` VG naming, branding, and plymouth (`"may confuse some users"`, https://github.com/QubesOS/qubes-anaconda/pull/4); check removed patches and guard conditions (`"show the warning unconditionally"`, https://github.com/QubesOS/qubes-anaconda/pull/1).
- Live ISO testing: maintainers boot real ISOs and report visual/runtime bugs (`"it doesn't work for me"`, https://github.com/QubesOS/qubes-anaconda/pull/33).
- UI placement and wording: even on AI-disclosed PRs, maintainers review placement and exact strings (`"put that message below the language selection"`, https://github.com/QubesOS/qubes-anaconda/pull/40).
- Rejection signals: weakening offline/no-mount guarantees (`#7`), duplicating an upstream rebase (`#3`, `#5`), or dropping an existing patch without explaining why (`#1`).

## 8. Avoid

- Editing `0001-profile-add-Qubes-OS.patch` to change `qubesos.conf` (`anaconda.spec.in:445` overwrites it with `Source1: qubesos.conf`).
- Bumping `version`, `rel`, or `%changelog` in a PR, or leaving `Patch00NN:` out of sync with the `.patch` filename.
- Enabling networking, os-prober, automatic mounting of existing partitions, or leaking `inst.*`/`resume` boot options into dom0.
- Writing 400+ word PR essays when the patch commit message already explains the change.

## 9. Sources

- Commit read: `388f85b243a922c3f3efd08f9a3c0d64f351eedd` (`main`, 2026-12-07)
- Links: https://github.com/QubesOS/qubes-anaconda, https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`)
