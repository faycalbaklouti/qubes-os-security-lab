# Family: installer

Installer Family Style Guide (`qubes-anaconda`, `qubes-anaconda-addon`, `qubes-blivet`, `qubes-initial-setup`, `qubes-lorax`, `qubes-lorax-templates`, `qubes-pykickstart`).

| Repository | Test | Guide |
|---|---|---|
| qubes-anaconda | `./qb -c anaconda -d host-fc41 package fetch prep build`, then an installer run (or `inst.updates=`) | [repos/qubes-anaconda.md](../repos/qubes-anaconda.md) |
| qubes-anaconda-addon | `./qb -c anaconda-addon -d host-fc41 package fetch prep build`, then a first-boot `initial-setup` run (GUI and TUI) | [repos/qubes-anaconda-addon.md](../repos/qubes-anaconda-addon.md) |
| qubes-blivet | `./qb -c blivet -d host-fc41 package fetch prep build`; upstream unit tests from `blivet-3.10.1-tests.tar.gz` | [repos/qubes-blivet.md](../repos/qubes-blivet.md) |
| qubes-initial-setup | `./qb -c initial-setup -d host-fc41 package fetch prep build`, then a first-boot run on Qubes OS | [repos/qubes-initial-setup.md](../repos/qubes-initial-setup.md) |
| qubes-lorax | `./qb -c lorax -d host-fc37 package fetch prep build` (R4.2 only; R4.3 uses Fedora's lorax) | [repos/qubes-lorax.md](../repos/qubes-lorax.md) |
| qubes-lorax-templates | `./qb -c lorax-templates -d host-fc41 package fetch prep build`, then build an ISO and boot the BIOS and UEFI menus | [repos/qubes-lorax-templates.md](../repos/qubes-lorax-templates.md) |
| qubes-pykickstart | `./qb -c pykickstart -d host-fc41 package fetch prep build`; `rpmbuild -ba --with runtests pykickstart.spec` runs upstream's tests | [repos/qubes-pykickstart.md](../repos/qubes-pykickstart.md) |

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
