# qubes-libwnck3

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c libwnck3 -d host-fc41 -d vm-fc44 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-libwnck3`-specific facts and exceptions.

## 1. What it is

`qubes-libwnck3` packages GNOME `libwnck3` (`43.0`) as RPMs for Qubes OS dom0 and Fedora VMs. Qubes carries this repo to apply a premultiplied-alpha icon-coloring fix (`libwnck-cairo-argb.patch`) on top of Fedora's Cairo-surface patches.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`.spec.in`, `.qubesbuilder`, C patches, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Patches:** Upstream GNOME patches (`libwnck_0001-*.patch` through `0005`, `libwnck3_handle_*.patch`) are `git format-patch` files with GNOME MR/issue URLs in `libwnck3.spec.in:11-22`. Qubes's `libwnck-cairo-argb.patch` (25 lines) uses an `Author:` header plus `git diff` matching libwnck's GNU-style 2-space C indentation and brace placement.
- **Untrusted inputs:** `.qubesbuilder:11-13` verifies the upstream tarball with `sha512: libwnck-@VERSION@.tar.xz.sha512`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.2/` and `/r4.3/` `gitlab-base.yml`, `gitlab-host.yml`, and `gitlab-vm-fedora.yml` (build, install, and `reprotest`).
- **Build-time tests:** None (`libwnck3.spec.in` has no `%check` section).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c libwnck3 -d host-fc41 package fetch prep build
  ./qb -c libwnck3 -d vm-fc44 package fetch prep build
  ```
- **Live verification:** Install rebuilt `libwnck3` in a Qubes OS 4.3 dom0/Xfce session and verify taskbar/pager window icons render with accurate colors and no crashes.

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` and `vm` RPM builds (`libwnck3.spec`). No Debian or Arch packaging.
- **RPM (`libwnck3.spec.in`, 87 lines):** `Version: @VERSION@`, `Release: @REL@%{?dist}`, 8 patches (`Patch2`-`Patch9`, lines 12-23), `%autosetup -n %{source_name}-%{version} -p1` (line 53), `%meson -Dgtk_doc=true` / `%meson_build` / `%meson_install` (lines 57-62), and `@CHANGELOG@` (line 87). Keeps legacy `Makefile` and `Makefile.builder`.
- **Versions and changelogs:** Maintainer-only `version 43.0-R` commits (`128ae56`, `3e03c72`) bump `rel` alone. PRs must not bump `rel`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits.
- **All-time (`--no-merges`):** 5 commits (Jul-Aug 2024), 100% Marek Marczykowski-Górecki. Median subject **26 chars**, p90 **33.2 chars**; 0 prefixes; 1/5 has a body (`406f0e6` explains `CAIRO_FORMAT_ARGB32` premultiplied alpha vs `_NET_WM_ICON` in 4 lines). 2/5 are `version 43.0-R` bumps.

## 6. PR descriptions

- **Dataset (the PR export):** 0 PRs on GitHub (all 5 commits were pushed directly to `main`). Follow the concise packaging PR norms in [the family guide](../families/packaging-userland.md).

## 7. What reviewers ask for

- No PR review threads exist in the PR export. Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Dropping or modifying Fedora's Cairo icon patch series (`Patch2`-`Patch6`) without testing `libwnck-cairo-argb.patch` on the updated base.
- Reformatting the C patch away from libwnck's GNU 2-space style, or bumping `rel` in a PR.

## 9. Sources

- Commit read: `3e03c72f13b0` (`main`, 2024-08-20).
- Repository: https://github.com/QubesOS/qubes-libwnck3
