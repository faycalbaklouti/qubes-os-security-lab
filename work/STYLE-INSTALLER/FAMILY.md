# Installer Family Style Guide (`qubes-anaconda`, `qubes-anaconda-addon`, `qubes-blivet`, `qubes-initial-setup`, `qubes-lorax`, `qubes-lorax-templates`, `qubes-pykickstart`)

## 1. What holds across this family

- Upstream wrappers dominate: five of the seven repositories (`qubes-anaconda`, `qubes-blivet`, `qubes-initial-setup`, `qubes-lorax`, `qubes-pykickstart`) are RPM packaging wrappers around upstream Fedora/rhinstaller components. Only `qubes-anaconda-addon` (native Python 3) and `qubes-lorax-templates` (Mako templates + GRUB/runtime config) hold Qubes-owned runtime source directly.
- RPM-only, host-only, build-only CI: every repository builds only RPMs for dom0 (`host` / `host-fc41`, or `host-fc37` for R4.2-only `qubes-lorax`) with no `debian/` or `archlinux/` packaging. Every `.gitlab-ci.yml` includes only `gitlab-base.yml` and `gitlab-host.yml` from `QubesOS/qubes-continuous-integration` (`prep:sources`, `build`, `install`, `repro`). None runs `.lint` (`black`/`pylint`), `mypy`, `.shellcheck`, or unit tests in CI.
- No in-repo test suites: none of the seven repositories ships a unit test suite in its own tree (`qubes-anaconda-addon`, `qubes-lorax-templates`, `qubes-initial-setup`, and `qubes-lorax` have no test files; in `qubes-anaconda`, `qubes-blivet`, and `qubes-pykickstart`, upstream tests live inside fetched tarballs and are unexecuted or disabled by default in spec `%check`). Behavioral proof comes from building the RPM with `qubes-builderv2` and testing on a live installer ISO, `inst.updates=` overlay, or first-boot `initial-setup` run.
- Installer openQA is manual: PR openQA jobs do not test installer flows (`"Pull request tests do not include installer, so I do that manually."`, https://github.com/QubesOS/qubes-anaconda-addon/pull/23), so maintainers value live ISO / first-boot testing and exact click-by-click reproduction steps for non-default layouts (`qubes-blivet#12`).
- No `qubes` library, `qubes.exc`, or `untrusted_` prefix: `git grep` finds 0 occurrences of `qubes.exc` and 0 occurrences of `untrusted_` across all seven repositories. `qubes-anaconda-addon` configures dom0 by spawning CLI tools (`qubes-prefs`, `qvm-pool`, `qvm-template`, `qubesctl`) via `pyanaconda.core.util.startProgram`. Security boundaries in this family are offline installation, never mounting pre-existing disks outside rescue mode, boot-argument scrubbing (`inst.*`/`resume`), USB lockout checks (`pyudev`), kickstart allow-lists, and verified upstream sources (SHA-512 `.UNTRUSTED` staging or signed git tags).
- Maintainers own version and release bumps: across all seven repositories, 100% of `version` and `rel` bump commits are authored by Marek Marczykowski-Górecki or Frédéric Pierret. PRs must never bump `version`, `rel`, or `%changelog`.
- Short plain commits: commits use plain sentence-case imperatives with no trailing period (median 18-40 chars on recent commits since 2024-12-14, 22-34 chars historically). Prefixes are uncommon (0% on code commits since 2024-12-14 in `qubes-anaconda` and `qubes-anaconda-addon`; 5-39% historically, mostly `ci:`, `travis:`, `.qubesbuilder:`, `rpm:`).
- Short PR bodies: across all 7 repositories (144 PRs total; 122 merged kept after excluding bots, `faycalbaklouti`, `hippalectryon-0`, and AI-disclosed PRs), pooled merged visible words have median 6.0, p75 26.8, p90 50.8 (maintainers n=101: median 4, p75 21.0; external human contributors n=21: median 27, p75 73.0). Zero of 122 use `<details>` folds, 1/122 uses headings (`qubes-anaconda#37`), and 65/122 reference an issue. Detailed technical rationale lives in the commit message or `.patch` header (`"See patch description for details"`, `qubes-anaconda#28`, `qubes-initial-setup#1`, `qubes-pykickstart#5`).

## 2. Shared RPM patch-wrapper conventions

Applies to `qubes-anaconda`, `qubes-blivet`, `qubes-initial-setup`, `qubes-lorax`, and `qubes-pykickstart`:

1. Format every patch with `git format-patch` and write a self-contained patch commit message explaining what breaks and why. Match the upstream component's coding style, logger, and exception types inside the patch.
2. When fixing a bug introduced by an existing Qubes patch in the queue, edit that `.patch` file in place (`qubes-anaconda` commits `874f6c96`, `f64c3325`, `4edce693`). When adding a new fix or upstream backport, append the next numbered `.patch` file and add its `PatchN:` line in `*.spec.in`.
3. Store Qubes-only files that do not exist upstream as `SourceN:` files rather than large patches (`qubes-anaconda#1`).
4. Do not add `Signed-off-by:` to repository commits (keep upstream patch headers intact when backporting); never bump `version`, `rel`, or `%changelog`.
5. Verify locally that `%autosetup` applies cleanly against the pinned upstream source (`.sha512` tarball or signed git tag), check touched scripts/modules with `python3 -m py_compile` or `shellcheck`, build with `./qb -c <component> -d <dist> package fetch prep build`, and test live.

## 3. Where the repositories differ

| Repository | Kind | R4.3 active | `.qubesbuilder` target | `Epoch` | Versioning / changelog | Source verification | Patch format in spec | Merged PRs kept (vw med / p75) |
|---|---|---|---|---|---|---|---|---|
| `qubes-anaconda` | Wrapper + profile + `.ks` | Yes | `host` | `1000` | `version` + `rel`, `@CHANGELOG@` | Distfiles SHA-512 | `Patch0001:`..`Patch0047:` (`-p 1`) | 35 (13 / 45.5) |
| `qubes-anaconda-addon` | Native Python 3 (Black 88) | Yes | `host` | None | `version` only (`Release: 1`), static `%changelog` | Git archive | None | 26 (11.5 / 31.5) |
| `qubes-blivet` | Wrapper (2 patches) | Yes | `host-fc41` | `1000` | `version` + `rel`, `@CHANGELOG@` | Distfiles SHA-512 (2 tarballs) | `Patch1:`..`Patch2:` (`-b1 -p1`) | 17 (3 / 11.0) |
| `qubes-initial-setup` | Wrapper (6 patches) | Yes | `host` | None | `version` + `rel`, `@CHANGELOG@` | Distfiles SHA-512 | `Patch1:`..`Patch6:` (`-p 1`) | 5 (24 / 30.0) |
| `qubes-lorax` | Wrapper (4 patches) | No (R4.2 only) | `host-fc37` | `1000` | `version` + `rel`, `@CHANGELOG@` | Distfiles SHA-512 | `Patch0:`..`Patch3:` (`-p1`) | 11 (0 / 4.5) |
| `qubes-lorax-templates` | Mako templates + GRUB cfg | Yes | `host` | None | `version` only (`Release: 1`), empty `%changelog` | Git archive | None | 18 (1.5 / 13.5) |
| `qubes-pykickstart` | Wrapper (2 patches) | Yes | `host-fc41` | `1000` | `version` + `rel`, `@CHANGELOG@` | Signed git tag (`bcl.asc`); no `Makefile` | `Patch0:`..`Patch1:` (both `0001-*.patch`) | 10 (4.5 / 11.2) |

Per-repository traps:
- `qubes-anaconda`: `anaconda.spec.in:445` installs `Source1: qubesos.conf` over the copy added by `0001-profile-add-Qubes-OS.patch`.
- `qubes-anaconda-addon`: formatted with `black` default 88 columns (`2fca23398cfc`), not 80; `dasbus` properties in `service/qubes_interface.py` must be manual and typed; Ben Grande uses full-URL trailers (`Fixes: https://...`, `For: https://...`).
- `qubes-lorax-templates`: wrap Qubes blocks in `## BEGIN QUBES [OS] SPECIFIC PART`; keep `grub2-bios.cfg` and `grub2-efi.cfg` identical; `tmplparser` converts `--except` to `--exclude` in `runtime-install.tmpl`.
- `qubes-lorax`: dropped from R4.3 (`qubes-os-r4.3.yml`); do not send R4.3 fixes there.
- `qubes-pykickstart`: migrated from distfiles tarballs + `Makefile` to signed git tags (`bcl.asc`, `cfd9e618`) and dropped legacy `Makefile`/`Makefile.builder` (`ae7889ae`); spec keeps `%bcond_with runtests` off by default.

## 4. Corrections and additions to the installed general skills

### 4.1 `qubes-code-quality/references/repos.md`: wrong line length for `qubes-anaconda-addon` and 6 missing installer repos

Current text (`references/repos.md:36`): `| qubes-anaconda-addon | builds only | none | 80 | none | 34 / 53; plain sentences |`, and the other 6 installer repos are omitted.

Evidence: `qubes-anaconda-addon` commit `2fca23398cfc` (`Apply python-black`) formatted all 11 Python files at Black's default 88 columns (68 lines are 81-88 chars; 491 double quotes vs 9 single). Running `black -l80` reformats 68 untouched lines. The other 6 repos have distinct build/patch/R4.3 rules (`qubes-lorax` is R4.2-only; `qubes-pykickstart` uses signed git tags and `%bcond_with runtests`).

Proposed replacement rows for the `references/repos.md` summary table (and link each repo to `references/repos/<repo>.md`):

```markdown
| qubes-anaconda | builds only (`host-fc41`, manual openQA) | none | upstream (patches) | upstream tarball only | 40 / 62 (recent); plain imperatives |
| qubes-anaconda-addon | builds only (`host-fc41`, manual openQA) | none (formatted with `black` default 88) | 88 | none | 26 / 42 (recent), 34 / 54 (all); plain sentences |
| qubes-blivet | builds only (`host-fc41`, no `%check`) | none | upstream (patches) | upstream `-tests` tarball (unused in spec) | 22 / 41 (all); plain imperatives, `ci:` |
| qubes-initial-setup | builds only (`host-fc41`, manual openQA) | none | upstream (patches) | none | 26 / 36 (all); plain imperatives |
| qubes-lorax | builds only (`host-fc37`, R4.2 only; dropped in R4.3) | none | upstream (patches) | none | 22 / 40 (all); `travis:`, `ci:` |
| qubes-lorax-templates | builds only (`host-fc41`, manual ISO boot) | none | n/a (Mako / GRUB cfg) | none | 27 / 55 (all); plain imperatives, `grub:` |
| qubes-pykickstart | builds only (`host-fc41`; `%bcond_with runtests` off) | none | upstream (patches) | upstream (`--with runtests`) | 18 / 25 (recent), 22 / 37 (all); plain imperatives |
```

### 4.2 `qubes-code-quality/SKILL.md` C2.3 & C2.5: `untrusted_`, `qubes.exc.*`, and misread `#30` parentheses citation

Current text (`SKILL.md` C2.3, C2.5): C2.3 requires `untrusted_` on untrusted-domain values; C2.5 says `On API-reachable paths raise qubes.exc.*, not bare ValueError. Catch specific exceptions. No ctypes in GUI tools [#484]. No extra parentheses [#30].`

Evidence: `git grep` shows 0 occurrences of `untrusted_` and 0 of `qubes.exc` across all 7 repos (`qubes-anaconda-addon` uses `pyanaconda`/`pykickstart`/`dasbus` and raises `KickstartValueError`, `Exception`, and `ValueError`). Moreover, `No extra parentheses [#30]` misreads https://github.com/QubesOS/qubes-anaconda-addon/pull/30: the comment came from a non-maintainer (`ryrona2`, `NONE`), the parentheses were standard `black` 88-column wrapping matching `disp_firewallvm_and_usbvm` above it, and `ryrona2` withdrew (`"Okay."`).

Proposed replacement text for C2.3 (append) and C2.5 (replace first four sentences, and drop `#30` from Section 10 Sources):

```markdown
- **C2.3 Untrusted input.** Values read from a less trusted domain carry the `untrusted_` prefix until they are validated. Validate once, where the data enters, and keep the validated value in a new variable. Prefer allow-lists and explicit safe tools to denylists ("an explicit extension blocklist seems like a wrong approach", [#21]). In installer repositories that do not receive cross-qube RPC (`qubes-anaconda*`, `qubes-blivet`, `qubes-initial-setup`, `qubes-lorax*`, `qubes-pykickstart`), match the component's own boundary checks instead (source `.UNTRUSTED`/SHA-512 or signed-tag checks, `KickstartValueError` allow-lists, `pyudev` checks, no-mount guards). [QS]
- **C2.5 Python as Qubes writes it.** On `qubesd`/Admin-API paths raise `qubes.exc.*`, not bare `ValueError`; repositories that do not import `qubes` (such as `qubes-anaconda-addon` and upstream installer patches) use their host framework's exceptions (`KickstartValueError`, `pyanaconda` or `blivet` exceptions). Catch specific exceptions. No `ctypes` in GUI tools [#484]. Keep `black`'s line-wrapping parentheses when a repository uses `black`. Don't work around incomplete test mocks in production code. More reviewer habits are in `qubes-maintainer-review` section 5. [QS]
```

### 4.3 `qubes-code-quality/SKILL.md` C4.1 / C4.2: too strict when a repository has no in-repo test suite

Current text (`SKILL.md` C4.1, C4.2): requires adding a three-arm unit test in the repository's own test framework (`./run-tests`, `pytest`, `codecov`).

Evidence: none of the 7 installer repos has an in-repo test suite or CI test job (`qubes-anaconda-addon#23` confirms PR openQA does not test the installer either). In wrapper repos, upstream tests live inside fetched tarballs (`qubes-anaconda/0047-...` patches upstream `tests/unit_tests/...`; `qubes-pykickstart/pykickstart.spec.in:4,61` gates upstream tests behind `--with runtests`).

Proposed replacement text (append to C4.1):

```markdown
In RPM patch-wrapper and installer repositories with no in-repo test suite (`qubes-anaconda*`, `qubes-blivet`, `qubes-initial-setup`, `qubes-lorax*`, `qubes-pykickstart`), patch upstream's unit tests inside the patch when practical (or run `--with runtests` where supported) and use a `qubes-builderv2` build plus live ISO, `inst.updates=`, or first-boot before-and-after verification as the three-arm proof.
```

### 4.4 `qubes-code-quality/SKILL.md` Section 5: missing RPM patch-wrapper and `version`/`rel` rules

Gap: `SKILL.md` has no rule covering `version`/`rel`/`%changelog` ownership, editing an existing `.patch` in place vs appending a new patch, or using `SourceN:` for Qubes-only files.

Evidence: across all 7 repos, 100% of `version`/`rel` bumps are by maintainers (`qubes-anaconda#37` confirmed leaving them untouched); `qubes-anaconda#1` requested `SourceN:` for Qubes-only files; `qubes-anaconda` `874f6c96`/`f64c3325`/`4edce693` edited existing patches in place while `b3c7fcb`/`20125464` appended numbered patches; `qubes-blivet#5` asked contributors to upstream changes when possible.

Proposed new rule C4.7:

```markdown
- **C4.7 Packaging wrappers and version bumps.** Never bump `version`, `rel`, or `%changelog` in a contributor PR; maintainers bump them at release time. In RPM patch-wrapper repositories, submit `git format-patch` patches with self-contained commit messages, edit an existing Qubes patch in place when fixing a bug in that patch, append a new numbered patch (and matching `PatchN:` in `*.spec.in`) for new fixes or upstream backports, keep Qubes-only files as `SourceN:` rather than large patches, and send general upstream fixes to upstream (`rhinstaller/*`, `storaged-project/blivet`, `pykickstart`) too.
```

### 4.5 `qubes-code-quality/SKILL.md` C5.1: commit subject cap and full-URL issue trailers

Current text (`SKILL.md` C5.1): caps subjects strictly at `60` characters and lists only `Fixes QubesOS/qubes-issues#N` / `QubesOS/qubes-issues#N`.

Evidence: `qubes-anaconda` recent commits since 2024-12-14 have p90 = 62.4 chars (`20125464` = 66, `f64c3325` = 62), and `qubes-anaconda-addon` recent commits (`7da0ac1`, `5b6d385`, `2e0429e`) use full URLs (`Fixes: https://github.com/QubesOS/qubes-issues/issues/N`, `For: https://github.com/QubesOS/qubes-issues/issues/N`).

Proposed replacement text for the two relevant sentences in C5.1:

```markdown
The subject is imperative, capitalised the way the repo does it, with no final period, aiming for 50-60 characters (up to 72 when naming an upstream version or option). ... It ends with the issue reference the repo uses (`Fixes QubesOS/qubes-issues#N`, bare `QubesOS/qubes-issues#N`, or `Fixes:` / `For:` full URLs where the repo uses them, such as `qubes-anaconda-addon`).
```

### 4.6 `qubes-description-quality/SKILL.md` D2.2 & D2.8: visible PR word target is too loose for installer repos

Current text (`SKILL.md` D2.2): `Whole visible text: target 150 words, limit 250` (based on a 190-word median across broader QubesOS repos).

Evidence: across all 7 installer repos (122 merged human PRs), pooled visible words have median **6.0**, p75 **26.8**, p90 **50.8** (maintainers n=101: median 4, p75 21.0; external human contributors n=21: median 27, p75 73.0), with **0/122** `<details>` folds and **1/122** headings. Three repos explicitly defer explanation to the patch header (`qubes-anaconda#28`, `qubes-initial-setup#1`, `qubes-pykickstart#5`). By contrast, our 3 open PRs in this family (`qubes-anaconda#42` 523 words, `#43` 467 words, `qubes-anaconda-addon#30` 485 words) are ~80x the pooled median and ~18x the external human median.

Proposed addition to D2.2 (below the budget table) and D2.8:

```markdown
For installer and RPM patch-wrapper repositories (`qubes-anaconda`, `qubes-anaconda-addon`, `qubes-blivet`, `qubes-initial-setup`, `qubes-lorax`, `qubes-lorax-templates`, `qubes-pykickstart`), put technical detail in the commit or `.patch` message and target 40-100 visible words in the PR description (hard limit 180 words for non-security, 250 for `sec`), while keeping full test traces folded in `<details>` as required by D2.6.
```
