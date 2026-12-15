# STYLE-BUILD-CI summary

Per-repository style guides for the build, CI and test repositories of Qubes OS, built from each repository's code, CI and lint configuration, git history, and the orchestrator's PR dataset (STYLE-DATA-20261214). Read-only work: nothing was posted, pushed, queued or mailed, and no submission was prepared, so no duplicate check was needed.

## Coverage

All 18 repositories have a guide in `repos/<repo>.md` with the nine required sections; PR data was complete for all 18 when the guides were written.

| Repository | Commit read | Commit window | PR data |
|---|---|---|---|
| openqa-tests-qubesos | `75ca7bd` main | since 2024-12-14 (302 after exclusions) | 68 PRs |
| qubes-builder | `571f0cd` main | last 150 (none since 2024-12) | 200 PRs (cap) |
| qubes-builder-archlinux | `02f6d3b` main | 9 recent + last 150 | 83 PRs |
| qubes-builder-debian | `4560d9d` main | 17 recent + last 150 | 100 PRs |
| qubes-builder-rpm | `0839bbf` main | since 2024-12-14 (31) | 163 PRs |
| qubes-builderv2 | `12fc331` main | since 2024-12-14 (371) | 200 PRs (cap) |
| qubes-builderv2-github | `4d5630e` main | since 2024-12-14 (35) | 34 PRs |
| qubes-gentoo | `b166e17` origin/release4.2 (master holds only a README) | last 150 on release4.2 | 21 PRs |
| qubes-infrastructure | `e7ba3ca` main | since 2024-12-14 (38) | 37 PRs |
| qubes-infrastructure-mirrors | `3832a0a` main | whole history (17) | 5 PRs |
| qubes-linux-template-builder | `44e9d8f` main | last 150 (none since 2023-07) | 27 PRs |
| qubes-release-configs | `0dac6e7` main | since 2024-12-14 (42) | 20 PRs |
| qubes-rpm | `9b89ed4` release4.0, `c449a12` release4.1 | whole history (13 + 1) | 5 PRs |
| qubes-template-configs | `d7a850a` main | whole history (40) | 11 PRs |
| qubes-template-kicksecure | `eb78da5` master | 11 recent + last 150 | **0 PRs** (GitHub fork; the dataset has none) |
| qubes-template-whonix | `c081c27` origin/trixie (master stale since 2023) | last 150 on trixie | 13 PRs |
| tests-hw-setup | `7ea9ebe` main | since 2024-12-14 (80) | 1 PR |
| qubes-continuous-integration | `47b178b` main | since 2024-12-14 (103) | 4 PRs |

Small template repositories share `shared/template-content.md` (template scripts of builder-rpm, -debian, -archlinux, template-whonix, -kicksecure); their per-repo files carry their own facts and point to it.

## Deliverables

- `repos/` (18 guides), `shared/template-content.md`, `FAMILY.md` (what holds, where the repositories differ, and 15 corrections to the installed skills with evidence and replacement text), `data/` (statistics as JSON and CSV, with `data/README.md` on method), this file, `STATUS`.

## Main findings

- Descriptions in this family are tiny: merged human PRs have a median of 5 visible words (outside contributors 18.5, p90 91; 840 PRs) and none uses `<details>`. The description skill's 150/250-word budget is far too loose here; FAMILY.md A1-A2 propose a 60/120 budget and the commit-body-plus-verification shape.
- The issue-reference form is functional: the build bot announces fix uploads only for `Fixes QubesOS/qubes-issues#N` (no colon) or `Fixes <full URL>` (qubes-builderv2-github `githubbuilder/notify_issues.py:45-50`). FAMILY.md B1 gives the replacement for the code skill's C5.1.
- Several repositories are not places to send PRs: the builder v1 repositories are retired and their PRs closed as obsolete; Whonix and Kicksecure templates are built from the Whonix and Kicksecure repositories, not the QubesOS copies; release configs, CI templates, infrastructure and the hardware lab are maintainer-run (FAMILY.md B5).
- 15 of the 18 repositories have no unit tests; the proof there is the real run (openQA job, template build and boot, a component pipeline with `CI_BRANCH_REF`, Salt on a test system), FAMILY.md B4.
- Our six open PRs in this family (builderv2 #272-#274, builder-rpm #161, builder-archlinux #83, gentoo #41) have 244-613 visible words each and no reply yet; each guide's sections 5-8 give the norms for revising them.

## Limits

- The PR dataset holds at most the 200 most recently updated PRs per repository (qubes-builderv2 and qubes-builder reach that cap), so older review culture there is sampled, not complete.
- AI-generated or AI-disclosed submissions were excluded by markers and known accounts; a few borderline outside PRs that read like generated text were kept in the counts but not used as examples.
- Maintainer roles were taken from a login list plus GitHub association, because the association alone understates roles (ben-grande shows as CONTRIBUTOR).
- The installed skills were read, not edited: FAMILY.md proposes the replacement text for the orchestrator to apply.
