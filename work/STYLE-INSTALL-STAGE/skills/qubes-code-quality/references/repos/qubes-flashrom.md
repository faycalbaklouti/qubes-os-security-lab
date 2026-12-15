# qubes-flashrom

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c flashrom -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Minimal 8-file RPM packaging repository for `flashrom` (firmware flash chip utility) in Qubes OS dom0 (R4.1 and R4.2). It imports Fedora's `flashrom.spec` directly with zero patches and no custom source code. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Fedora-derived spec (`flashrom.spec.in`, 77 lines):** Tabs between tag and value (`lines 1-31`), `%autosetup -p1 -n %{name}-v%{version}` (`line 48`), Meson build with `%meson -Dtests=disabled` (`line 53`), and `uaccess` udev rule rewrite (`line 50`).
- **Source verification:** `.qubesbuilder:7-8` verifies `flashrom-v@VERSION@.tar.bz2` via `.sha512`; `Makefile:27-31` mirrors this with `.UNTRUSTED` staging.

## 3. Tests and CI

No unit tests (`-Dtests=disabled` in `flashrom.spec.in:53`) or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.1/` (`gitlab-base.yml`, `gitlab-dom0.yml`) and `r4.2/` (`gitlab-base.yml`, `gitlab-host.yml`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c flashrom -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `flashrom.spec` for `host/rpm`.
- **Release quirk:** `version` (`1.3.0`) expands `@VERSION@` (`spec.in:2`), while `Release: 1%{?dist}` is hardcoded (`spec.in:3`) even though a `rel` file (`1`) exists. `%changelog` uses `@CHANGELOG@` (`spec.in:77`). Maintainers (`marmarek`) own imports and bumps.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`2` human commits, last commit 2023-06-19, both by `Marek Marczykowski-Górecki`):
- **Subject length:** median 31.5 chars, p90 36, max 36; 0 prefixed; 0 bodies (`Import flashrom-1.3.0-1.src`, `Add qubes-builder integration and CI`).

## 6. PR descriptions

From the PR export: **0 PRs** exist on GitHub (both commits were pushed directly by `marmarek`). Follow the [family guide](../families/packaging-system.md) (concise plain summary, Fedora SRPM source reference, and folded build/test traces).

## 7. What reviewers ask for

No GitHub PR review history exists (`0` PRs). Follow the Fedora-spec sync rules in the [family guide](../families/packaging-system.md): minimal delta from Fedora's `flashrom.spec`, verified `.sha512` tarball, and green `qubes-builderv2` build/install checks.

## 8. Avoid

- Diverging from Fedora's `flashrom.spec` or forgetting to check `Release:` (`spec.in:3` does not currently use `@REL@`).
- Removing the `libusb-compat-0.1-devel` Fedora >= 37 conditional (`flashrom.spec.in:16-20`).

## 9. Sources

- Commit read: `f2e351d0e9fb` (`main`, 2023-06-19)
- Upstream repo: https://github.com/QubesOS/qubes-flashrom
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.1/`, `r4.2/` `gitlab-{base,dom0,host}.yml`)
