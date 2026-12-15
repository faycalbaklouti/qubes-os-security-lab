# COVERAGE-GAPS-20261215: summary

Planning lane, 15 Dec 2026, 01:26 to 02:30 UTC. It updates the coverage-gap plan of 14 Dec with round 3 and writes one ranked brief per remaining gap. Nothing was posted, pushed, commented, mailed or queued; no lab was booted and no subagent was started. Deliverables in this folder: `PLAN.md` (the 96-row table, the ranked briefs, the open gaps without a brief, the 84 covered rows with evidence, and the method), `briefs/EXP-U55.md` to `briefs/EXP-U66.md` (one self-contained file per brief), this file and `STATUS`.

## Counts per status

| Status | 14 Dec, rows 1 to 93 | 15 Dec, rows 1 to 93 | 15 Dec with new rows 94 to 96 |
|---|---:|---:|---:|
| covered | 59 | 84 | 84 |
| partly | 26 | 8 | 10 |
| uncovered | 8 | 0 | 1 |
| tracker-only | 0 | 1 | 1 |
| Total | 93 | 93 | 96 |

Round 3 moved 25 rows to covered: 18 from partly (7, 8, 17, 25, 39, 40, 44, 55, 56, 57, 64, 66, 70, 77, 78, 83, 90, 92) and 7 from uncovered (12, 13, 28, 32, 75, 88, 89). Row 93 (user-reported non-security bugs) is tracker-only with no lane, as the user decided. Rows 3, 5, 33, 38, 58, 63, 69 and 85 stay partly covered. The new rows are 94 (community BSD guest templates, partly), 95 (the Xen 4.22 code R4.4 will ship, uncovered) and 96 (the dom0 side of `qubes-vm-update`, partly). Row 4 stays covered but has a time-bound re-check: eight Xen advisories go public on 15 Dec at 12:00 UTC.

## Top briefs by rank

| Rank | Brief | Why it is ranked there |
|---:|---|---|
| 1 | EXP-U55: Xen MSI-X descriptor lifetime and stale table entry | The one EXP-U39 bug a default-config HVM qube with a device (sys-net, sys-usb) can drive alone, guest to Xen, in shipped R4.3.2; no pre-fix effect shown yet |
| 2 | EXP-U56: Xen 4.20 to 4.22, the guest-reachable code R4.4 will ship | 3,039 upstream commits, about 10,800 lines added on guest-reachable paths, never read against the Qubes threat model; fixes found now land before R4.4 |
| 3 | EXP-U57: independent check of the side-channel numbers posted on qubes-issues#11369 | Our public comment rests on an unverified lane; the lazy-FPU result would mean stock R4.3.2 on AMD Family 25 is exposed |
| 4 | EXP-U58: SecureDrop Workstation data paths | High-risk users; the server, submission and USB paths were not run because the lab was too slow |
| 5 | EXP-U59: firewall qubes on minimal and Whonix templates | Common user setup; EXP-U40's traffic check was inconclusive and the failure cases ran on full templates only |
| 6 | EXP-U60: the eight Xen advisories of 15 Dec | Time-bound; start at 12:00 UTC unless the orchestrator's own re-check already ran |

The rest: EXP-U61 (Ansible verification, only if the running EXP-U45-ver leaves its items open), EXP-U62 (`qubes-vm-update` output into dom0), EXP-U63 (independent live re-run of EXP-U36 on R4.4), EXP-U64 (coreboot and Dasharo on QEMU q35 with swtpm; the board-only items are listed in the brief), EXP-U65 (KDE in dom0) and EXP-U66 (the BSD-guest project's other releases).

## Which model did which step

| Step | Model |
|---|---|
| Reading the 14 Dec plan and every round-3 summary, verdict table and prompt | anthropic/claude-opus-5-5 |
| Probes on aws, aws2, aws3 and aws4 (lane state, tracker history, delta snapshots, coverage ledger, Xen diffstat, `vmupdate/` sizes, capacity checks, transcript model counts) | anthropic/claude-opus-5-5 |
| The 96-row table, the ranking, the 12 briefs, PLAN.md, this file and STATUS | anthropic/claude-opus-5-5 |

This session's transcript (`/srv/lanes/COVERAGE-GAPS-20261215/out.jsonl` on aws2) has 307 assistant entries at 02:16 UTC, all `anthropic/claude-opus-5-5`; no refusal fallback answered. skills loaded: clear-human-communication 2026-12-15 02:00 UTC (no code, no commit and no public text was written, so qubes-code-quality and qubes-description-quality did not apply).

## For the orchestrator

- Two verifier lanes are running on aws2: EXP-U37-ver (since 15 Dec 00:42 UTC) and EXP-U45-ver (since 14 Dec 23:24 UTC), both on Claude Opus 5.5. EXP-U58 leaves EXP-U37's findings to EXP-U37-ver, and EXP-U61 is only a fallback for EXP-U45-ver.
- EXP-U57's finder (EXP-11369-SIDECHAN) has no transcript on aws2 and no model record. Look up its model before dispatching EXP-U57; if it was Anthropic, run EXP-U57 on Gemini 4 Neon.
- No record of the scheduled XSA re-check was found in the tracker's `ops/` files. If your job list has it, drop EXP-U60.
- The FINDINGS-EXP-U32 to U49 write-up lanes have only plans or notes, no STATUS, and nothing of theirs is in the tracker at `f3af19b`. The task named their tracker write-ups as a source; they don't exist yet, so this plan rests on the lane summaries.
- Capacity at 01:55 UTC: aws3 and aws4 both `CAPACITY OK` with 4 of 5 private labs in use. Wave 1 in PLAN.md section 2.2 uses one slot on each.

## Checks

- Every row of the 15 Dec table was compared with the round-3 lane summaries and verifier verdicts; every brief names what round 3 already did, so it isn't repeated. Two briefs were narrowed after the running verifier lanes were found (EXP-U58, EXP-U61).
- Style check, run for information only with `--kind issue` (these are internal planning documents; nothing here is posted, published or queued). SUMMARY.md: 65 FAIL, 17 WARN; briefs/EXP-U55.md: 84 FAIL, 47 WARN; PLAN.md: the same classes at its size. Every FAIL is a rule for public texts that an internal plan has to break or doesn't need: internal lane and lab names, model names (the task asks for them per brief and step), the `Models used:` line and the closing disclosure line. The WARNs are semicolons, parenthetical asides, long sentences and dense identifiers; they were left as they are because these files are dispatch documents for lanes, not prose for maintainers.
- No duplicate check against submissions was needed: the lane prepares nothing that can become a PR, issue, comment or mail.
