# qubes-desktop-linux-i3

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | none; run i3 in dom0 with the built package |
| Lint | none in CI |
| Reuse | the shared desktop-environment guide (`%settings_replace`) |
| Fixtures | none |

Read at `40bb085eec2b` (main, 2026-02-08). PR data: 56 PRs (2016-05 to 2026-11). Shared rules for the desktop packages: [[the desktop-environment notes](../families/desktop-ui.md#desktop-environments)](../families/desktop-ui.md#desktop-environments). The Qubes i3 configuration and status bar live in [qubes-desktop-linux-i3-settings-qubes](qubes-desktop-linux-i3-settings-qubes.md).

## 1. What it is

The Qubes build of the i3 window manager (4.25.1): the upstream tarball plus one patch, `0001-Show-qubes-domain-in-configurable-colored-borders.patch`, which draws window borders in the qube's label colour, shows the qube name, and lets users raise the border width above a minimum ([#53](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/53)).

## 2. Code style

- The patch's C follows i3's own style. When upstream moves, the patch is regenerated against the new release rather than piled on ("Patch has been remade to adapt to the upstream changes", [#54](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/54)).
- Behaviour inside the patch changes only on purpose: "old code returned 0 for BS_NONE, is changing it to 3 really intentional here?" ([#53](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/53)).
- The spec applies the patch as `Patch0:` with `%autosetup -p1` (`i3.spec.in:10,113`); Debian applies it through `series-debian.conf`.

## 3. Tests and CI

`.gitlab-ci.yml` includes both `r4.2` and `r4.3` templates. `.qubesbuilder` builds dom0 and template RPMs and Debian packages from `debian-pkg/debian` with `debian-quilt`. No tests: run i3 in dom0 with qubes of several labels. A contributor's useful test note: "I built and I'm currently running it without issues." ([#52](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/52)). marmarek pushes updates to R4.3 and asks whether they also apply to R4.2 ([#54](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/54)).

## 4. Packaging

- An upstream update changes `version`, resets `rel`, replaces the hash file (`i3-<version>.tar.xz.sha512`, not `.asc.sha512`, [#49](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/49)), refreshes the patch and adjusts `i3.spec.in` (`db3d31a`). The download URL in `.qubesbuilder` uses `@VERSION@` ([#54](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/54)).
- `debian-pkg/debian/changelog`: add a new entry at the top ([#29](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/29)).
- Build failures are fixed or the target dropped on purpose ([#40](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/40), [#43](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/43)).

## 5. Commits

3 human non-version commits since 2024-12-14; 29 in five years: subject median 31, p90 40 characters; 17% prefixed (`ci:`, `debian:`, `spec:`); 24% have a body; one references an issue. Upstream updates use the subject "Update to upstream version X" (three times in five years).

## 6. PR descriptions

40 merged human PRs: median 15.5 visible words, p75 27, p90 50; 10% reference an issue, 15% are empty.
- [#52](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/52) (contributor, 27 words): the update, the test, and that the patch needed no change.
- [#53](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/53) (contributor, 24 words): the new option and `Fixes: QubesOS/qubes-issues#N`.
- [#55](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/55) (contributor, 23 words): three bullets for version, patch and a dropped upstream feature.

Closed without merge (15 human PRs): nine one-colour PRs that marmarek asked to combine because "merging one will make others conflicting" ([#17](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/17)), and competing upstream-update PRs, of which only one per version was merged ([#15](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/15), [#28](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/28)).

## 7. What reviewers ask for

marmarek (17 of 19 team comments): changelog and hash-file conventions ([#29](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/29), [#49](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/49)), green builds ([#40](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/40), [#43](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/43)), intentional behaviour changes ([#53](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/53)), release relevance ([#54](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/54)), signed commits (fepitre, [#42](https://github.com/QubesOS/qubes-desktop-linux-i3/pull/42)).

## 8. Avoid

- Replacing changelog history; one PR per small variant.
- Silent behaviour changes while rebasing the patch.
- Configuration changes here: they belong in i3-settings-qubes.

## 9. Sources

Commit `40bb085eec2b`; `i3.spec.in`, `series-debian.conf`, `.qubesbuilder`, `Makefile`, `debian-pkg/debian/changelog`, commit `db3d31a`. Data: the GitHub PR export the PR export (2026-12-14), `data/commit_norms_5y_quiet_repos.json`, `data/pr_stats.json`.
