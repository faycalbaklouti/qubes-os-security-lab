# qubes-gentoo

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | build and run the package in a Gentoo template (no CI) |
| Lint | none in CI |
| Reuse | the overlay's ebuild conventions |
| Fixtures | none |

Read at `origin/release4.2` `b166e17` (2024-12-10); the default branch `master` (`6360417`) holds only a README pointing to the release branches. Commits: none on `master` since 2024-12-14, so the last 150 on `release4.2` (2023-02 to 2024-12) are used. PRs: 21 (2021-03 to 2026-12), 13 merged, almost all from outside contributors.

## 1. What it is

The Gentoo ebuild repository (overlay) for the Qubes Gentoo template, one git branch per Qubes release (`release4.1`, `release4.2`). It packages the Qubes VM components (`app-emulation/qubes-core-agent-linux`, `qubes-core-qrexec`, `qubes-gui-agent`, and 11 more) plus `app-text/pandoc-bin`, with a shared `eclass/qubes.eclass`. The template itself is built by qubes-builder-gentoo, which reads default profiles from its `scripts/distribution.sh` (fepitre on https://github.com/QubesOS/qubes-gentoo/pull/22).

## 2. Code style

- Layout per release branch: `metadata/layout.conf` (`masters = gentoo`), `profiles/repo_name`, `keys/qubes-developers-keys.asc`, `eclass/qubes.eclass`, and one directory per package with `files/` and a signed `Manifest`.
- Each versioned ebuild (`qubes-core-qrexec-4.2.21.ebuild`) is a symlink to a hidden per-package template, `.qubes-core-qrexec.ebuild.0`; a version bump adds a symlink, drops the oldest, and regenerates the Manifest (commits "app-emulation/qubes-utils: bump to version 4.2.18", "... drop old", "Regenerate all Manifests").
- Follow Gentoo conventions: `GPL-2` style license names (https://github.com/QubesOS/qubes-gentoo/pull/5), slot operators such as `:=` for rebuild triggers (#8), current EAPI and eclasses (#17, #20).
- Paths must match where the consumer looks, independent of `$(get_libdir)`: udev rules belong in `/usr/lib` (#28) and the gpg-split server where qrexec calls it (#2).

## 3. Tests and CI

None in the repository; fepitre tests PRs by hand and planned CI for the overlay (https://github.com/QubesOS/qubes-gentoo/pull/36). Test a change by building and running the package in a Gentoo template with this overlay enabled (`emerge` the package, then exercise the Qubes feature it provides), and say so in the PR (#17: "built an run-tested").

## 4. Packaging

The ebuilds are the packaging. Version bumps and Manifest regeneration are done by fepitre with a tool that also removes old versions; bump PRs from others were closed (#22: "I've some tool that already do it automatically and also clean up too old versions."; #29). Manifests are PGP-signed, so a PR that changes files leaves the Manifest refresh to the maintainer (#17).

## 5. Commits

| Measure | Last 150 on `release4.2` |
|---|---|
| Subject format | `category/package: summary`, 95% (`app-emulation/qubes-gui-agent: bump to version 4.2.13`) |
| Case after the prefix | lowercase 95% |
| Subject length, median / p90 | 49 / 57 characters |
| Body present | 0.7% |
| Size, median | 2 files (symlink and Manifest), 28 lines |
| Signed | 100% |

Authors: fepitre 146, then four contributors with one or two commits. Merges are fepitre's.

## 6. PR descriptions

Merged PRs (13): median 21 visible words, p75 41, p90 78; 15% empty; no headings, lists or folds. Contributors explain the Gentoo-specific cause in a few sentences. Good examples:
- https://github.com/QubesOS/qubes-gentoo/pull/28 (35 words): wrong udev rules directory and the visible effect (no qrexec prompt on attach).
- https://github.com/QubesOS/qubes-gentoo/pull/8 (31 words): why a `:=` dependency on xorg-server, with the qubes-issues link.
- https://github.com/QubesOS/qubes-gentoo/pull/5 (13 words): the convention, with a link to the Gentoo devmanual.

Five PRs are open (opened between 2025-03 and 2026-12), only #36 with a maintainer reply. One of them is our own #41, whose body has 613 visible words against the repository median of 21.

## 7. What reviewers ask for

There are no review threads in the dataset; fepitre comments and merges. His comments show two norms: version bumps are his (#22, #29), and new packages wait until he can test them (#15).

## 8. Avoid

- Bump PRs, Manifest regeneration in contributor PRs, and edits to versioned symlinks instead of the `.ebuild.0` template.
- Long descriptions: two or three sentences on the Gentoo-side cause and the visible effect are the norm here.
- Assuming Gentoo's own AI-contribution ban governs this QubesOS repository; Qubes' policy applies, but keep in mind the overlay is consumed by Gentoo users.

## 9. Sources

- Code at `origin/release4.2` `b166e17`: `README.md`, `metadata/layout.conf`, `eclass/qubes.eclass`, `app-emulation/qubes-core-qrexec/` (symlinked ebuilds, `Manifest`).
- Threads: https://github.com/QubesOS/qubes-gentoo/pull/N for N = 2, 5, 8, 15, 17, 20, 22, 28, 29, 36, 41.
