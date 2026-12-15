# qubes-xorg-x11-drv-libinput

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c xorg-x11-drv-libinput -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-xorg-x11-drv-libinput`-specific facts and exceptions.

## 1. What it is

`qubes-xorg-x11-drv-libinput` packages the upstream X.Org `xf86-input-libinput` driver (`1.5.0`) for Qubes OS dom0 (Fedora). It was imported from Fedora SRPM `xorg-x11-drv-libinput-1.5.0-2.src` in November 2026 for Qubes OS 4.3 and `devel`.

## 2. Code style

- **No linter configs or lint CI:** Pure RPM packaging repo with one Fedora patch and one Xorg config snippet; `.gitlab-ci.yml` does not include `common.yml`.
- **Patch and config style:** `0001-Add-a-DPIScaleFactor-option-as-temporary-solution-to.patch` is a Fedora `git format-patch` matching X.org C style. `71-libinput-overrides-wacom.conf` uses tab-indented `Section "InputClass"` syntax.
- **Untrusted inputs:** `.qubesbuilder:7-9` pins the upstream tarball with `sha512: xf86-input-libinput-@VERSION@.tar.xz.sha512`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.3/gitlab-base.yml`, `/r4.3/gitlab-host.yml`, `/devel/gitlab-base.yml`, and `/devel/gitlab-host.yml` (the only repo in this family already wired into `/devel/`).
- **Build-time tests:** None (`xorg-x11-drv-libinput.spec.in` has no `%check` section).
- **Local build command (from `qubes-builderv2`):**
  ```sh
  ./qb -c xorg-x11-drv-libinput -d host-fc41 package fetch prep build
  ```
- **Live verification:** Install the built RPM in a Qubes OS 4.3 dom0 and verify Xorg loads `libinput_drv.so` with working keyboard/pointer/touchpad input.

## 4. Packaging

- **Pure builderv2:** Created in Nov 2026 (`1f442e1`) with `.qubesbuilder` only and no legacy `Makefile` or `Makefile.builder`. Do not add them.
- **Targets (`.qubesbuilder`):** `host` RPM only (`xorg-x11-drv-libinput.spec`). No VM, Debian, or Arch packaging.
- **RPM (`xorg-x11-drv-libinput.spec.in`, 83 lines):** `Version: @VERSION@`, `Release: @REL@%{?gitdate:.%{gitdate}git%{gitversion}}%{?dist}`, `xserver-sdk-abi-requires` for `ansic` and `xinput` (lines 33-34), `%autosetup -p 1` (line 46), `autoreconf --force -v --install` (line 49), `%configure --disable-static --disable-silent-rules` (line 50), installs `71-libinput-overrides-wacom.conf` (line 60), and `@CHANGELOG@` (line 83).
- **Versions and changelogs:** `version` (`1.5.0`) and `rel` (`2`) are maintainer-managed; PRs must not bump `rel`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`, equals all-time):** 2 commits, 100% Marek Marczykowski-Górecki (`e645191` `Import xorg-x11-drv-libinput-1.5.0-2.src` and `1f442e1` `Add qubes-builder integration and CI`). Median subject **38 chars**, p90 **39.6 chars**; 0 prefixes, 0 bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 0 PRs on GitHub (both commits were pushed directly to `main`). Follow the concise packaging PR norms in [the family guide](../families/packaging-userland.md).

## 7. What reviewers ask for

- No PR review threads exist in the PR export. Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Adding legacy `Makefile` or `Makefile.builder`.
- Dropping `xserver-sdk-abi-requires` (`ansic`/`xinput`, lines 33-34) or `Provides/Obsoletes: xorg-x11-drv-synaptics`.
- Bumping `rel` in a PR.

## 9. Sources

- Commit read: `1f442e1baaee` (`main`, 2026-11-02).
- Repository: https://github.com/QubesOS/qubes-xorg-x11-drv-libinput
