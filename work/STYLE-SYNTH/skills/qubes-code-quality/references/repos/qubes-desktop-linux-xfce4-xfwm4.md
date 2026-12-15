# qubes-desktop-linux-xfce4-xfwm4

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | none; build and run xfwm4 in dom0 |
| Lint | none in CI |
| Reuse | the patch series and the shared desktop-environment guide |
| Fixtures | none |

Read at `4ff19c6e6061` (main, 2026-11-14). PR data: 25 PRs (2019-10 to 2026-11). Shared rules for the desktop packages: [[the desktop-environment notes](../families/desktop-ui.md#desktop-environments)](../families/desktop-ui.md#desktop-environments).

## 1. What it is

The Qubes build of the Xfce window manager xfwm4 4.18.0: the upstream tarball plus nine patches that colour each window's frame and title by its qube's label, prefix titles with the qube name (also for windows from a GUI domain), fall back to red when colours can't be read, and keep window-state files only when `SaveOnExit` is on.

## 2. Code style

- All changes are patches (`0001-Qubes-decoration.patch` ... `0009-Keep-state-files-only-when-SaveOnExit-is-true.patch`); upstream files are never edited in place. A new patch is `0010-*.patch`, added as `Patch9:` in `xfwm4.spec.in` (lines 14-22) and to `series-debian.conf`.
- The two lists have drifted: `series-debian.conf` still names `0009-XXX-Reduce-error-trap-leak.patch`, which `08a11f2` ("Drop patch not applicable to 4.16") removed from the repository and the spec. Don't copy that entry; keep any cleanup in its own commit.
- C in the patches follows xfwm4's style; reviews check ownership and leaks ("This will will still leak the memory", [#1](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/1)).
- Patches that Xfce could take go upstream first, and the PR links the merge request ([#23](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/23)).

## 3. Tests and CI

`.gitlab-ci.yml` includes the `r4.3` templates. `.qubesbuilder` builds RPMs for `host-fc41`, `vm-fc40`, `vm-fc41` and Debian packages for `vm-bookworm` and `vm-noble` through `debian-quilt` and `series-debian.conf`. No tests: check frames and titles for qubes of several labels, dom0 windows and GUI-domain windows; a screenshot of the full screen shows the result ([#24](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/24) fixed how dom0's name appears).

## 4. Packaging

- `version` 4.18.0, `rel` 4. The tarball is fetched from archive.xfce.org and checked against `xfwm4-4.18.0.tar.bz2.sha512` (`Makefile` `%: %.sha512` rule with an `.UNTRUSTED` suffix until verified).
- Debian packaging lives in `debian-pkg/debian/`; its changelog moves with marmarek's `version X` commits (`4908785`).
- Work for Xfce 4.20 lives on a separate `xfce-4.20` branch ([#21](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/21)).

## 5. Commits

3 human non-version commits since 2024-12-14 (1 by hippalectryon left out); 18 in five years: subject median 33, p90 49; 17% prefixed (`ci:`, `.qubesbuilder:`); half have a body; 2 reference an issue. Say what the patch does: a commit titled "patch_signed" (`45fb594`) tells a reader nothing.

## 6. PR descriptions

19 merged human PRs: median 5 visible words, p75 20, p90 57; none reference an issue by keyword, 26% are empty, 11% show an image.
- [#17](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/17) (contributor, 10 words): "This caused both a memory leak and quadratic CPU use."
- [#24](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/24) (marmarta, 23 words): the visible problem and who found it.
- [#6](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/6) (contributor, 78 words): what the patch does, how colours are chosen, the issue it fixes.

## 7. What reviewers ask for

marmarek (12 of 15 team comments): correct memory handling ([#1](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/1)), upstream status ([#23](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/23), ben-grande: post a comment when upstream merges), versions for older branches ([#6](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/6)), and usability over theoretical gains: focus-stealing limits that break "save as" dialogs were turned down ([#20](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/20)).

## 8. Avoid

- Editing upstream sources outside a patch, or a patch missing from one of the two lists.
- Focus or input-handling defaults that cost common workflows.
- Commit titles that don't describe the patch.

## 9. Sources

Commit `4ff19c6e6061`; `xfwm4.spec.in`, `series-debian.conf`, `.qubesbuilder`, `Makefile`, commits `08a11f2`, `45fb594`, `4908785`. Data: the GitHub PR export the PR export (2026-12-14), `data/commit_norms_5y_quiet_repos.json`, `data/pr_stats.json`.
