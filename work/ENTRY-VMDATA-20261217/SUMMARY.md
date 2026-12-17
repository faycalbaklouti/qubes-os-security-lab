# ENTRY-VMDATA-20261217: summary

Task: find the handlers where qubesd and dom0 tools act on qube-controlled data that no lane had reviewed line by line, review them, and rank what is left. The scope covers FeaturesRequest and its extensions, NotifyTools, NotifyUpdates, app menus and icons, the QubesDB keys a qube writes, qvm-template, backup restore, and PostInstall. Main and release4.3 were both checked. The files are INVENTORY.md (one row per entry point) and FINDINGS.md (F1, L1, N1), with raw files in `logs/` and `scripts/`.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T19:02Z

## Counts

| | Rows |
|---|---:|
| Entry points in the inventory | 45 |
| Reviewed earlier, with line-level evidence named per row | 36 |
| of those, re-read now because of a later commit or an aspect the earlier review didn't cover (rows 1, 6, 23, 25, 33, 38, 41) | 7 |
| No earlier line-level evidence, or evidence with a stated gap, reviewed now (rows 4, 7, 10, 12, 14, 28, 29, 42, 44) | 9 |
| Rows that could not be reviewed | 0 |
| Findings | 1 (F1, availability only, not security) |
| Leads | 1 (L1, duplicate of our QubesOS/qubes-issues#11358) |
| Notes | 1 (N1, no boundary crossed) |

## Ranking of what is left (worst plausible severity under the Qubes threat model)

1. F1 `[bug:mid]` proposed (the priority judge may prefer `bug:low`, which earlier availability findings from a qube got). Any qube can make dom0 store icons without limit through `qubes.SyncAppMenus` and fill dom0's root filesystem. This was shown live on bare-metal R4.3.2 at small scale: 16.8 MB per icon, icons kept across calls, and an icon stored even for an entry without `Name`. It affects availability only, so by the 14 Dec decision it gets a tracker note, not an upstream post. No user report was found.
2. L1 `[sec:low]`, already filed by us as QubesOS/qubes-issues#11358 with QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-core-admin#1032. duplicate of https://github.com/QubesOS/qubes-issues/issues/11358. No new work.
3. N1: no security impact. A boot-mode default user requested by a template skips the `default_user` character check, but it only reaches qrexec argv for that same template's qubes.

The nine newly reviewed rows are clean. The main ones: `supported-rpc.*` from template-based qubes and every dom0 user of it; the Whonix-side handlers EXP-U7 left unread, where the legacy services are removed in Whonix 18 and the live sdwdate-gui client only calls its configured gateway; the qubesd appmenus extension and the GUI-domain services it calls; and the new `qvm-copy-from-vm`, where `qfile-dom0-unpacker` is setuid root, so its `chroot()` confinement holds for a non-root dom0 user.

## Lab use and cleanup

- aws3, aws4 and e2e1 (the KVM hosts behind the standing nested labs) didn't answer SSH at 19:39 UTC (connection timed out), so their labs couldn't be reached. For the orchestrator: those hosts may be down.
- The live test ran on perf2bm (bare metal, KSM off, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`) with one throwaway AppVM `e2e-vmdata-sync`. There was no package swap, no qubesd restart and no policy change. START and END lines were appended to `/root/e2e/SWAP.log`. The qube and its appmenus directory were removed, and free space on dom0 root returned to within 1 MB of the starting value (log lines at 19:43:50Z). `/root/e2e/LOCK` (dated 17:39 UTC, someone else's) was left as it was. I didn't take it, since no package was swapped.
- No other lab resources were started.

## Text checks

No text in this lane is meant for posting, and nothing was queued. `style-check --kind issue` on FINDINGS.md reports 22 FAIL and 36 WARN. The FAILs are the run and lane IDs, the lab host and qube names, the lab path and the missing public disclosure line. The verifier needs those, so they stay in this internal record. The WARNs are identifier density, semicolons and long sentences in a `file:line`-heavy record, and they stay too. If F1 becomes a tracker note, a Claude writer lane writes that note from FINDINGS.md and runs the check on it then.

## Models used (from this lane's transcript: 340 assistant messages, all `anthropic/claude-opus-5-5`, no refusal fallback)

| Step | Model |
|---|---|
| Inventory from the code (both branches) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Evidence search in lane records and the tracker | Claude Opus 5.5 |
| Line-by-line review of the rows without evidence | Claude Opus 5.5 |
| Live test on perf2bm (script and run) | Claude Opus 5.5 |
| Duplicate searches (tracker, lane records, anonymous GitHub search) | Claude Opus 5.5 |
| INVENTORY.md, FINDINGS.md, SUMMARY.md | Claude Opus 5.5 |

No subagents were started. The submission council wasn't run, because nothing was prepared for submission. The verifier ENTRY-VMDATA-20261217-ver should come from another model family.

## Files

- `INVENTORY.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`
- `logs/01-perf2bm-appmenus-icon-storage.log`: the live run
- `scripts/appmenus_live.sh`: the live test, cleanup included
