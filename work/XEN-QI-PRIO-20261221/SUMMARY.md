# XEN-QI-PRIO-20261221: summary

This lane judged the 23 planned QubesOS/qubes-issues items about unpatched Xen problems. It checked each fact sheet against its sources, the code and the package versions, and set the decision, kind, priority and template. The writers should use the `FACTS-<n>.final.md` files, not the planning lane's sheets. The full reasoning is in `PRIORITY.md`, and one row per item is in `PRIORITY.tsv`. Nothing was posted, edited, queued or mailed.

## Counts

| Decision | Count | Items |
|---|---:|---|
| file (new issue) | 10 | 2, 4, 5-03, 5-05, 8, 9, 11, 14, 15, 45 |
| update (issue-edit of our own issue) | 3 | 1 (#11325), 32 (#11369), 55 (#11420) |
| hold | 10 | 3, 5-01, 12, 23, 24, 38, 41, 44, 56, 57 |
| merge | 0 | |

| Tag | Filed or updated | Held (grade if filed later) |
|---|---|---|
| sec:high | 2 (1, 2) | |
| sec:mid | 2 (4, 55) | 1 (38) |
| sec:low | 1 (15) | |
| bug:mid | 3 (8, 9, 11) | |
| bug:low | 4 (5-03, 5-05, 14, 45) | 9 (3, 5-01, 12, 23, 24, 41, 44, 56, 57) |
| feat:low | 1 (32, title unchanged) | |

Templates for the 10 new issues: `Bug report (Markdown template)` for 2, 4, 8, 9 and 11, and `Minor bug report (Markdown template)` for 5-03, 5-05, 14, 15 and 45. No item needs an @ben-grande mention.

## What changed from the plan

- Denial of service is not a security issue under the Qubes threat model. Items 5-03, 5-05, 8, 9, 11, 14 and 45 therefore go from `sec` to `bug`, and their texts must say "no security impact demonstrated". Items 8, 9 and 11 stay mid, because any qube's kernel or the default `sys-net` and `sys-usb` can crash or hang the host. Items 5-03 and 5-05 drop to low, because they need a separate QEMU compromise first.
- Ten holds. Item 3 isn't reachable on default Qubes, because the Qubes libxl patches stop the chain. In 5-01 the overwrite needed dom0 to rebind a driver at a chosen moment, and the lost interrupts weren't observed. Item 12 has a negligible cross-domain effect in Qubes. Items 23 and 24 are harness-only, and Marek already closed the item 23 fix in qubes-vmm-xen#229. The #6829 thread already links our PRs (38). The proof for 41 shows traffic kept flowing. For 44, no effect beyond malformed fragments was shown. Items 56 and 57 are harness-only Windows driver issues with maintainer fixes posted upstream, and the 57 hardening was already closed in qubes-vmm-xen-windows-pvdrivers#9.
- #11369 becomes an issue edit, not a comment, because the issue is ours.
- Fact corrections, all marked `[corrected]` in the final sheets:
  - #11420: the tested Windows tools 4.3.0-1 are only in `current-testing`. R4.3 `current` ships 4.2.2-1 with an older, untested `xenvbd` (`054c2e534d01`), so the claim that it is affected was removed.
  - 15: the 12 leaked dom0 addresses came from stock 4.22.0, not from the R4.4 hypervisor. The attacker must control a PV kernel, not just QEMU.
  - 45: only path 1 was reproduced on the shipped Qubes kernel.
  - 5-05: the precondition is an MSI-only device together with an MSI-X device in one qube.
  - 9: "permanently" became "for the 40 seconds the test waited", and PVH was not tested.
  - 8: the test used the serial port's interrupt, not the PIT.
  - 14: the layout precondition and the Ubuntu dom0 used in the runs are now stated.
- Verified, not changed: the "Xen AGENTS.md section 5.1" citation is real. xen.git staging's contributor guide treats defects that need a stub domain's privileges over its target as ordinary public bugs. This is now in the sheets of items 1, 2, 4, 5-03 and 5-05.

## Notes for the orchestrator

- File item 2 before the #11325 edit, so that the edit can link to it. Keep the #11325 edit consistent with the queued `XEN-11325-followup-mail`.
- Ten new issues on qubes-issues in one day is a lot for the maintainers. Spacing out the `P: minor` ones is worth considering.
- Runs that would change a hold: item 23 live on a dom0, item 5-01 without dom0's help or with interrupt delivery checked, item 44 showing where the out-of-page data goes, and Windows tools 4.2.2-1 for #11420.
- 5-01, 5-03 and 5-05 haven't been reported to the Xen Project. Xen's guide asks for such bugs to be posted publicly on xen-devel.
- For 56, a short request to update the `xenvif` pin is worth filing once Tu Dinh's series lands upstream.

## How it was checked

- Xen: depth-1 git snapshots from xenbits of staging 4d908c5ec8, stable-4.19 f671f965a5 and stable-4.22 59e7e39179. The functions named in the filed sheets were read there. `git ls-remote` confirmed that these heads and stable-4.20 and 4.21 are unchanged since the recheck. xenbits gitweb now serves a bot check, so git was used instead.
- Qubes: qubes-vmm-xen `release4.3` 60777e8 and `main` 9b0525d, with all patches scanned for the affected files; qubes-linux-kernel heads; the qubes-vmm-xen-windows-pvdrivers pins and tags; the installer tags; the R4.3 `current` and `current-testing` package lists of 21 Dec.
- Windows PV drivers: a `xenvbd` clone from xenbits to compare the two pins. `xenvif` master is unchanged.
- Tracker at 583df300 (on `origin/main`). All cited files exist there, and none changed in the 6 newer commits.
- GitHub: the hourly snapshot for #11325, #11369 and #11420, plus anonymous API calls. These covered #6829 (body, comments, timeline), qubes-vmm-xen-windows-pvdrivers#9, qubes-vmm-xen#229, and 11 duplicate searches on qubes-issues, open and closed. Four searches hit the shared rate limit on the lane host and were repeated from the lab host. No duplicate was found for any filed item.

## Models used

| Step | Model |
|---|---|
| Reading the inputs, checking facts against proofs, code and packages, duplicate searches, grading, all files of this lane | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max). All 86 assistant messages of this session's transcript ran on it, with no refusal fallback and no subagents. |

The findings and the planning sheets come from earlier lanes, whose own records name their models. The planning lane ran on Gemini 4 Neon and Gemini 4 Carbon.

## Lane rules

- skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, qubes-maintainer-review, 2026-12-21T04:45Z (also in `NOTES.md`). No context compaction happened during the lane.
- Style check: every proposed title (13, including the two kept titles) ran through `style_check.py --kind issue --repo QubesOS/qubes-issues`. There was no FAIL or WARN on any title, only INFO lines with the length (57 to 82 characters before the tag). The FAILs in those runs came from the placeholder body used to check the titles, which has no disclosure line and no security grounds. They don't apply to the fact sheets, which are internal and not posted. The writers must run the check on their final texts.
- Read only apart from this lane dir. No subagents, no Matrix posts, no JUDGE-QUEUE items. Upstream sources were kept under `/var/tmp/XEN-QI-PRIO-20261221` on aws2, and the comment-checker hook fired once on downloaded Xen sources. Those are upstream comments, not ours, and the files were moved out of the workspace. Both are removed at the end.

## Deliverables in this directory

- `PRIORITY.tsv` (23 rows), `PRIORITY.md`, `SUMMARY.md` (this file), `NOTES.md` and `STATUS`.
- `FACTS-1.final.md`, `FACTS-2.final.md`, `FACTS-4.final.md`, `FACTS-5-03.final.md`, `FACTS-5-05.final.md`, `FACTS-8.final.md`, `FACTS-9.final.md`, `FACTS-11.final.md`, `FACTS-14.final.md`, `FACTS-15.final.md`, `FACTS-32.final.md`, `FACTS-45.final.md` and `FACTS-55.final.md`.
