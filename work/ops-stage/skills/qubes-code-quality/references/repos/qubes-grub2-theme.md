# qubes-grub2-theme

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c grub2-theme -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Small RPM packaging repository for the Qubes OS GRUB2 boot theme (`grub2-qubes-theme`), derived from KDE's `breeze-grub` tarball with 3 Qubes color/layout patches and `splash.svg` rasterized to an 8-bit PNG via GraphicsMagick. It is low-churn (last commit February 2023). See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Spec (`grub2-qubes-theme.spec.in`):** Minimal 46-line spec using `%autosetup -n %{base_name}-%{version} -p1` (`line 29`). Rasterizes `splash.svg` with `gm convert -size 1920x1080 -background none -depth 8` (`line 33`; 8-bit depth is mandatory for GRUB, fixed after a regression, and GraphicsMagick replaced ImageMagick).
- **Patches (`0001`–`0003`):** Standard `git format-patch` patches adjusting theme colors and menu geometry (`grub2-qubes-theme.spec.in:17-19`).
- **Source verification:** `.qubesbuilder:7-8` verifies `breeze-grub-@VERSION@.tar.xz` via `.sha256`; `Makefile:13-17` mirrors this with `.UNTRUSTED` staging.

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.1/` (`gitlab-base.yml`, `gitlab-dom0.yml`) and `r4.2/` (`gitlab-base.yml`, `gitlab-host.yml`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c grub2-theme -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `grub2-qubes-theme.spec` for `host/rpm` (`Provides: qubes-grub = %{version}-%{release}`, `spec.in:23`).
- `version` (`5.14.4`) and `rel` (`5`) expand `@VERSION@` and `@REL@`; `%changelog` uses `@CHANGELOG@` (`spec.in:46`). Maintainers (`marmarek`, `fepitre`) bump `version`/`rel`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`18` human commits, last commit 2023-02-05; 9 `Frédéric Pierret (fepitre)`, 8 `Marek Marczykowski-Górecki`, 1 `Mateusz Piórkowski`):
- **Subject length:** median 21 chars (29.5 non-bump), p90 39, max 44, 0 over 60, 0 trailing periods.
- **Prefixes:** 4/18 (22.2%) prefixed (`travis:`, `.qubesbuilder:`). Non-bump commits use sentence case (`Force grub splash image to 8-bit color`).
- **Bodies & trailers:** 4/18 (22.2%) have a body (median 1 line); 2 bare `QubesOS/qubes-issues#N`. Median 1 file changed.

## 6. PR descriptions

From all 6 PRs (6 merged human: 5 `fepitre`, 1 `mati7337`; 0 closed-unmerged, 0 excluded):
- **Length:** Median 2 visible words, p75 6, max 9; 2/6 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#6](https://github.com/QubesOS/qubes-grub2-theme/pull/6) (`mati7337`, 1w): links `qubes-issues#5009` for the ImageMagick -> GraphicsMagick switch.
  - [#5](https://github.com/QubesOS/qubes-grub2-theme/pull/5) (`fepitre`, 8w): "Add builds for R4.2 with Qubes Builder v2"

## 7. What reviewers ask for

No review comments across the 6 PRs; keep changes small, verify 8-bit PNG rendering (`-depth 8`), and pass `qubes-builderv2` build/install checks.

## 8. Avoid

- Dropping `-depth 8` from `gm convert` (`grub2-qubes-theme.spec.in:33`) or switching back to ImageMagick.
- Bumping `version`/`rel` in non-release PRs.

## 9. Sources

- Commit read: `7e892f89ca68` (`main`, 2023-02-05)
- PR dataset:  (6 PRs; 6 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-grub2-theme
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.1/`, `r4.2/` `gitlab-{base,dom0,host}.yml`)
