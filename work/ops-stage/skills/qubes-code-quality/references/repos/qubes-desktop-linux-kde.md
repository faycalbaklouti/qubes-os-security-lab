# qubes-desktop-linux-kde

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | JavaScript, packaging (spec, Debian, Makefile) |
| Test | none; check in a Plasma session on a new and an existing profile |
| Lint | none in CI |
| Reuse | the shared desktop-environment guide (`%settings_replace` in `%triggerin`) |
| Fixtures | none |

Read at `1d5bd00adbcf` (main, 2026-11-13). PR data: 24 PRs (2016-02 to 2026-11). Shared rules for the desktop packages: [[the desktop-environment notes](../families/desktop-ui.md#desktop-environments)](../families/desktop-ui.md#desktop-environments).

## 1. What it is

`kde-settings-qubes`: Plasma as a Qubes desktop. `qubes-generate-color-palette` (Python, run at login) turns qube labels into Breeze window-decoration colour schemes; `11-qubes.js` and `plasmoidsetupscripts/template.js` swap Kickoff for the Qubes menu; `kde-panel-layout.patch` adjusts the default panel; skeleton configs set first-login defaults; `config/10-gui-daemon-shmoverride.conf` hooks the Wayland session.

## 2. Code style

- Plasma update scripts are plain JavaScript with tab indents and `var` (`11-qubes.js:1-15`), written like upstream's scripts: a wrapper pattern that "None of the upstream scripts in there have" was dropped after asking Plasma developers ([#19](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/19)).
- `qubes-generate-color-palette` reads labels through `qubesadmin` with a fallback (lines 1-12).
- Spec triggers edit other packages' files, so they must be idempotent and keep a backup: the layout patch is applied only if `qubesMenu` isn't already there and the original is kept as `.qubes-orig` (`kde-settings-qubes.spec.in:116-121`).
- Data from outside the process gets validated even when it comes from dom0 ([#2](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/2)).

## 3. Tests and CI

`.gitlab-ci.yml` includes the `r4.3` templates; `.qubesbuilder` builds RPMs only, for dom0 and Fedora (no Debian). No tests. Check in a Plasma session on a new profile and on an existing one, since skeleton configs don't reach existing users ([#21](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/21)), and in both X11 and Wayland sessions when the change touches session setup ([#23](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/23)).

## 4. Packaging

- `Makefile` `install` names each file with `install -D -m`; new files are added there and to `%files`.
- `%triggerin -- kde-settings` and `-- plasma-desktop` adjust menu prefixes and layouts, `%settings_replace` swaps the plasmoid setup scripts.
- Dependencies are part of behaviour: "Add dependencies for X11 Plasma KDE Desktop Environment", "Add missing dependency on patch", "Don't rely on kdelibs"; marmarek checks what a dependency pulls in ("This will install both X11 and Wayland versions", [#23](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/23)).
- `version` 6.2.0, `rel` 3; marmarek bumps.

## 5. Commits

3 human non-version commits since 2024-12-14 (1 by hippalectryon left out); 20 in five years: subject median 35, p90 53; 10% prefixed; 75% have a body; 10 reference an issue (`Fixes: QubesOS/qubes-issues#N`). Subjects are capitalized imperatives naming the dependency or file.

## 6. PR descriptions

19 merged human PRs: median 4 visible words, p75 10, p90 22; 11% reference an issue, 11% are empty.
- [#23](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/23) (contributor, 27 words): "Making KDE work on a fresh Qubes 4.2.4 install."
- [#20](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/20) (contributor, 10 words): "It's an obsolete KDE 4 package." plus `Fixes:`.
- [#2](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/2) (contributor, 63 words): why to validate a value even though it "isn't really a security risk".

## 7. What reviewers ask for

Only marmarek reviews (12 comments): a specific issue behind the change ([#19](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/19)), existing installs and backups ([#21](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/21)), dependency side effects ([#23](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/23)), correct spec macros ([#5](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/5)), building on every target or dropping it ([#14](https://github.com/QubesOS/qubes-desktop-linux-kde/pull/14)).

## 8. Avoid

- JavaScript idioms upstream Plasma scripts don't use; triggers that patch twice.
- Skeleton-only fixes presented as fixing existing users.
- Unexplained new dependencies.

## 9. Sources

Commit `1d5bd00adbcf`; `Makefile`, `kde-settings-qubes.spec.in`, `11-qubes.js`, `qubes-generate-color-palette`, `.gitlab-ci.yml`, `.qubesbuilder`, `README.md`. Data: the GitHub PR export the PR export (2026-12-14), `data/commit_norms_5y_quiet_repos.json`, `data/pr_stats.json`.
