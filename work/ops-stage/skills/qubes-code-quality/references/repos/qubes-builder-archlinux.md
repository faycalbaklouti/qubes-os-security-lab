# qubes-builder-archlinux

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Shell |
| Test | `./qb -c builder-archlinux -t archlinux template all` (template build), then boot the template |
| Lint | none in CI |
| Reuse | the stage scripts and helpers of `template_archlinux/` (shared template-content guide) |
| Fixtures | none: build and boot the template |

Read at `02f6d3b` (main, 2026-11-19). Shared rules for the template scripts: [the template-content notes](../families/build-ci.md#template-content). Commits: 10 since 2024-12-14 (9 after excluding 1 by the AI account), so the last 150 commits (2015-10 to 2026-11) are also given. PRs: 83 (2015-05 to 2026-12), of which 63 merged PRs by maintainers and regular contributors, 39 of them from outside contributors.

## 1. What it is

The Arch Linux template content (`template_archlinux/`) that builderv2 runs to build the archlinux template (`qubesbuilder/plugins/template/__init__.py:432` in builderv2), plus the legacy builder v1 Arch plugin (`Makefile.archlinux`, `prepare-chroot-*`, `update-*-repo.sh`), which is no longer supported (marmarek on https://github.com/QubesOS/qubes-builder-archlinux/pull/82). The template is community-maintained: outside contributors wrote most merged PRs.

## 2. Code style

See the shared guide. Specific to this repository:
- Stage scripts start `#!/bin/bash -e` with the vim modeline, an `echo "--> Archlinux <script>"` banner, and `set -x` when `VERBOSE >= 2` or `DEBUG > 0` (`template_archlinux/04_install_qubes.sh:1-9`).
- Legacy and builderv2 paths differ in variable names; keep both working (`CACHEDIR` vs `CACHE_DIR`, `IS_LEGACY_BUILDER`, `template_archlinux/04_install_qubes.sh:11-21`).
- Commands run inside the chroot through `"${TEMPLATE_CONTENT_DIR}/arch-chroot-lite" "$INSTALL_DIR" /bin/sh -c ...` (`02_install_groups.sh:37,42`, `04_install_qubes.sh:37-69`), with the proxy exported as `ALL_PROXY=$REPO_PROXY NO_PROXY=127.0.0.1` (`04_install_qubes.sh:23`).
- Qubes repository definitions for pacman are per release in `repos/archlinux-qubes-repo-<release>-<current|current-testing>.conf`; the Arch master keys are in `keys/`, regenerated from the archlinux.org master-keys page (https://github.com/QubesOS/qubes-builder-archlinux/pull/64).
- The build environment must not leak into the template; copy build-time files like `resolv.conf` and remove them in `09_cleanup.sh` (marmarek on PR #7).

## 3. Tests and CI

`.gitlab-ci.yml` includes only the shared r4.3 and devel `gitlab-vm-archlinux-build-template.yml` jobs, so CI builds the archlinux template; there is no lint job. Build locally from builderv2 (`./qb -c builder-archlinux -t archlinux template all`). Arch moves fast and CI breaks often for outside reasons; maintainers re-run it with `PipelineRetry` and state whether a failure is related (https://github.com/QubesOS/qubes-builder-archlinux/pull/73).

## 4. Packaging

Nothing to package or bump. Repository setup inside the template comes from packages: on a template-side version, marmarek pointed at qubes-meta-packages' `archlinux/PKGBUILD-repo.install`, and the remaining work landed in #68 (https://github.com/QubesOS/qubes-builder-archlinux/pull/56).

## 5. Commits

| Measure | Since 2024-12-14 (9) | Last 150 (149) |
|---|---|---|
| Subject length, median / p90 | 24 / 70 | 39 / 67 |
| Prefixed `component: summary` | 44% (`fix:`, `ci:`) | 18% (`ci:` 7, `gitlab-ci:` 3, `prepare-chroot-builder:` 3, `template:` 3) |
| Body present / median lines | 67% / 3.5 | 48% / 2 |
| qubes-issues reference | 44% (bare `QubesOS/qubes-issues#N` line) | 11% (2% `Fixes`) |
| Signed commits | 100% | 78.5% (older community commits are unsigned; merges are signed) |
| Files / lines per commit, median | 1 / 8 | 1 / 6 |

Authors over the last 150: marmarek 50, fepitre 22, Olivier Medoc 22, ejose19 8, Demi Marie Obenour 6, pqg 6.

## 6. PR descriptions

Merged PRs (63): median 15 visible words, p75 32, p90 48; maintainers 3, other contributors 17. 19% are empty, 10% use bullets, 11% code blocks (version strings, commands), none use headings or folds. 22% reference a qubes-issues ticket. Median 12 changed lines, one commit, 3.5 days to merge.

Good examples:
- https://github.com/QubesOS/qubes-builder-archlinux/pull/64 (49 words): which keys were added and where each one comes from, so a reviewer can regenerate them (fepitre did, and confirmed in a signed comment).
- https://github.com/QubesOS/qubes-builder-archlinux/pull/12 (48 words): which tools were missing and an honest note that the root cause wasn't investigated.
- https://github.com/QubesOS/qubes-builder-archlinux/pull/33 (112 words): the upstream change (linked Arch news) and why a glob is used.

Closed without merge (16): a different PR with the same fix was merged (#59 for #61, #24 for #25, #51 for #52, #56 for #68, #32 for #33), the change belonged in core-agent-linux (#14), unsigned code (#15), a branch full of reverted commits (#6), and maintainers' own experiments (#41, #43, #44).

## 7. What reviewers ask for

marmarek gives 51 of 67 reviews.
- **The owning component.** "This isn't place for such modifications. The right one is core-agent-linux." (https://github.com/QubesOS/qubes-builder-archlinux/pull/14); #56 (qubes-meta-packages).
- **Signed code.** "could you sign your code (either signed tags or commits)?" (https://github.com/QubesOS/qubes-builder-archlinux/pull/15).
- **A clean branch.** "Most of those changes are reverted in later commits. Can you cleanup this?" with the hint to cherry-pick onto a fresh branch (https://github.com/QubesOS/qubes-builder-archlinux/pull/6). Related fixes may share a PR "but separate commits" (#62).
- **Keep configs portable.** A setting that points at a separate file breaks when `builder.conf` is copied elsewhere (https://github.com/QubesOS/qubes-builder-archlinux/pull/55).
- **Nothing from the build host in the template.** #7.
- **Exact process handling.** On #58, `kill -9` doesn't let `unshare` kill its child; send SIGTERM instead.

## 8. Avoid

- Re-sending a fix that another open PR already has; check open PRs first (five closed PRs here were duplicates).
- Template-side copies of repository or proxy configuration that packages already provide.
- Regenerated keyrings without the source of each key.
- Unsigned commits or branches with reverted work.

## 9. Sources

- Code at `02f6d3b`: `.gitlab-ci.yml`, `README.md`, `template_archlinux/04_install_qubes.sh`, `repos/`, `keys/`; builderv2 `qubesbuilder/plugins/template/__init__.py`.
- Threads: https://github.com/QubesOS/qubes-builder-archlinux/pull/N for N = 6, 7, 12, 14, 15, 24, 25, 32, 33, 41, 43, 44, 51, 52, 55, 56, 58, 59, 61, 62, 64, 68, 73, 82.
