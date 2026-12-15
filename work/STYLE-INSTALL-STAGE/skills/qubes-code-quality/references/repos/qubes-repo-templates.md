# qubes-repo-templates

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c repo-templates -d host-fc41 -d vm-fc41 -d vm-bookworm -d vm-archlinux package fetch prep build` |
| Lint | none in CI |
| Reuse | `repos/Makefile`, shared by the RPM, Debian and Arch builds |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Cross-distro packaging repository (`qubes-repo-templates`) that installs `/etc/qubes/repo-templates/qubes-templates.repo` and the Qubes template repository GPG keys (`4.3` and `devel`, official and community) across dom0 RPM, VM RPM, Debian/Ubuntu DEB, and Arch Linux packages. See the [family guide](../families/packaging-system.md) for shared multi-distro packaging norms.

## 2. Code style

- **Install Makefile (`repos/Makefile`, 10 lines):** Tab-indented `install -d` and `install -m 0644` commands reused by RPM (`spec.in:23`), Debian (`debian/rules:16`), and Arch (`archlinux/PKGBUILD.in:24`). Keep all three distro manifests synchronized whenever adding or removing a key file in `repos/`.
- **RPM spec (`rpm_spec/qubes-repo-templates.spec.in`, 33 lines):** `BuildArch: noarch`; explicitly sets `%attr(664, root, qubes) /etc/qubes/repo-templates/qubes-templates.repo` (`line 26`, allowing the `qubes` group to edit template repo config) and lists every key explicitly in `%files` (`lines 27-30`).
- **Debian (`debian/`):** Minimal `dh $@` `debian/rules`, `debian/install`, `debian/control` (`Build-Depends: debhelper, gnupg`).
- **Arch Linux (`archlinux/PKGBUILD.in`, 27 lines):** 4-space indentation, `# shellcheck disable=SC2154` above `$pkgdir` (`line 23`), `md5sums=(SKIP)`, vim modeline (`line 27`).

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`, and `r4.3/gitlab-vm.yml` (Fedora, Debian, Arch Linux, Ubuntu builds and install checks).
- Local builds via `qubes-builderv2`:
  ```sh
  ./qb -c repo-templates -d host-fc41 -d vm-fc41 -d vm-bookworm -d vm-archlinux package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-14` builds `rpm_spec/qubes-repo-templates.spec` (`host/rpm` and `vm/rpm`), `debian` (`vm/deb`), and `archlinux` (`vm/archlinux`).
- `version` (`4.3.2`, no `rel` file; RPM hardcodes `Release: 1%{?dist}` at `spec.in:3`, `%changelog` uses `@CHANGELOG@`) and `debian/changelog` track releases. Maintainers (`marmarek`, 9/10 recent bumps) handle version/changelog bumps.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (3 human commits, all by `Marek Marczykowski-Górecki`; 0 excluded):
- **Subject length:** median 16 chars (18 non-bump), p90 20, max 20, 0 prefixed; 1 body (`bare QubesOS/qubes-issues#N`). Median 2 files changed (`Add devel repos keys`, `version 4.3.2`, `Package for Arch`).
From all-time history (`29` human commits): median 17 chars, p90 45, 13.8% prefixed (`ci:`, `rpm:`, `debian:`).

## 6. PR descriptions

From all 7 PRs (7 merged human, 0 closed-unmerged; 0 excluded; 5 `marmarek`, 2 `fepitre`):
- **Length:** Median 3 visible words, p75 6, max 9; 1/7 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#5](https://github.com/QubesOS/qubes-repo-templates/pull/5) (`marmarek`, 3w): "QubesOS/qubes-issues#9125"
  - [#3](https://github.com/QubesOS/qubes-repo-templates/pull/3) (`marmarek`, 3w): "Add new keys too"

## 7. What reviewers ask for

No review comments across the 7 maintainer-authored PRs; note from commit history (`a1ef39f` / [#5](https://github.com/QubesOS/qubes-repo-templates/pull/5)) that adding keys without updating `repos/Makefile` and `%files` required a follow-up PR.

## 8. Avoid

- Adding a GPG key in `repos/` without updating all four places: `repos/Makefile`, `rpm_spec/qubes-repo-templates.spec.in`, `debian/install`, and verifying Arch's `PKGBUILD.in`.
- Changing permissions on `qubes-templates.repo` away from `664 root:qubes` (`spec.in:26`).
- Bumping `version` or `debian/changelog` in a non-release PR.

## 9. Sources

- Commit read: `40d5fc14e48a` (`main`, 2026-09-20)
- PR dataset:  (7 PRs; 7 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-repo-templates
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-{base,host,vm}.yml`)
