# COVERAGE-UPDATE-20261217-B: coverage map and submission table brought to 17 Dec 23:15 UTC

Internal lane note. R = `/srv/qubes-lab/runs/completion-20261212` on the lab host. I edited both files in place, each after a backup next to it. Nothing was published, posted, mailed or queued. These are internal records, so no style-check was run.

Backups: `R/COVERAGE-GAPS-20261217/PLAN.md.before-COVERAGE-UPDATE-20261217-B` and `R/SUBMISSION-GAP-20261217/TABLE.md.before-COVERAGE-UPDATE-20261217-B`. Before the upload, both live files had the md5 of their backups (1cc7c72b..., 5f3cad44...), so no other lane's edit was overwritten. After the last upload (00:25Z), PLAN.md is 947e5b9c... and TABLE.md d9d6b1fc... (unchanged since 23:18Z); both match my working copies. No row was deleted: PLAN.md keeps all 98 section 1 rows and gains 3 repository lines, 1 hardware line and 6 follow-up lines; TABLE.md gains 7 rows. Every table keeps one column count throughout (checked).

## PLAN.md (coverage map)

No section 1 row changed its rating, so the counts stay covered 96, hardware-only 1 and tracker-only 1.

| Where | Change | Evidence |
|---|---|---|
| Status counts table | new column "17 Dec 23:15 UTC" (same values); the hardware-only line says row 5's AMD part ran and waits for its verifier | rows below |
| New paragraph "Update of 17 Dec 23:15 UTC" | what moved and why | this file |
| Section 1 header | last status column renamed "17 Dec 23:15" (values unchanged from 19:40) | - |
| Row 1 | evidence: ENTRY-XEN results (FINDING-01 `bug:low`, LEAD-01 upheld) from ver2, HW-AMD1BM XTF runs on Zen 5 (unverified). Gap: AMD part partly run, verifier not started, amd1bm down since about 22:29Z; EXP-U67-01 still held, revision with its Claude writer, the Gemini-fallback judge verdict doesn't count | aws `ENTRY-XEN-20261217-ver2/SUMMARY.md`, `ENTRY-XEN-20261217-ver/SUMMARY.md` (pointer line), `HW-AMD1BM-20261217/NOTES.md`, `JUDGE-QUEUE/items/EXP-U67-ver-xen-gnttab-cache-flush-overrun.json`, `JUDGE-QUEUE/verdicts/EXP-U67-ver-xen-gnttab-cache-flush-overrun.json`; aws2 count of EXP-U67-ver (last write 22:58Z, no STATUS) |
| Row 2 | evidence: ENTRY-XEN covered the PV stub-domain hypercalls, no finding | `ENTRY-XEN-20261217/SUMMARY.md` |
| Row 3 | gap: HW-AMD1BM is the bare-metal AMD check, spare igb found, no result yet, host down | `HW-AMD1BM-20261217/NOTES.md` |
| Row 4 | evidence: stable-6.6 and 6.1 ship for no supported release; N-01 `bug:low` | `ENTRY-UPDATES-20261217/STATUS`, `ENTRY-UPDATES-20261217-ver/SUMMARY.md` |
| Row 5 (stays hardware-only) | evidence: HW-AMD1BM lazy FPU on bare-metal Zen 5 (channel present with the stock default, 0 reads with `eager-fpu=1`; the finder's results). Gap: the AMD part is no longer hardware-only, it waits for its verifier; the Intel hybrid part still has no host | `HW-AMD1BM-20261217/NOTES.md`; aws2 transcript count (Opus 169 at 23:08Z); `/srv/lanes/HW-AMD1BM-20261217-ver/` has only lane.conf |
| Row 6 | evidence and gap: ENTRY-XEN FINDING-02 `bug:low` (Claude ver2), FINDING-03 duplicate; the tracker note isn't published | `ENTRY-XEN-20261217-ver2/SUMMARY.md`, `ENTRY-XEN-F02-WRITER-20261217/STATUS`, `ORCHESTRATOR-DECISIONS.md`, `proof-for-publish/xen__xenstored__r44-releasedomain-watch/` |
| Row 10 | evidence: LX-01 verdict; gntdev overflow also on the stock kernel. Gap: EXP-U69-01 mailed 19:42Z, follow-up 22:41Z | `ENTRY-UPDATES-20261217-ver/STATUS`, `LEFTOVER-XFAM-20261217/SUMMARY.md`, `JUDGE-QUEUE/done/EXP-U69-netback-zc-mail.md`, `JUDGE-QUEUE/done/EXP-U69-netback-zc-addendum.md` |
| Row 11 | gap (00:05Z): the USB/IP checks couldn't run on amd1bm (no BMC virtual USB device). The xHCI passthrough reset the host 2 of 2 times, as in qubes-issues#8322, so the hardware-only reason stays valid | `HW-AMD1BM-20261217/SUMMARY.md` (check 4), STATUS done |
| Rows 1, 3, 5 (00:05Z, verifier added 00:25Z) | gap cells rewritten with the AMD results, confirmed across families. The AMD parts of rows 1, 3 and 5 are done; row 5 stays hardware-only for the Intel hybrid CPU | `HW-AMD1BM-20261217/SUMMARY.md` (checks 1 to 3c), proof-for-publish/ (5 folders) |
| Row 15 | evidence: ENTRY-QREXEC chain, 0 findings | `ENTRY-QREXEC-20261217{,-ver}/SUMMARY.md` |
| Row 18 | evidence: ENTRY-ADMINAPI (L1 `sec:low`, #11423; L2 refuted; O2, O3) and ENTRY-VMDATA (F1, L1, N1). Gap names #11423 | `ENTRY-ADMINAPI-20261217-ver/SUMMARY.md`, `ENTRY-VMDATA-20261217{,-ver}/SUMMARY.md`, `JUDGE-QUEUE/done/ENTRY-L1-WRITER-20261217.md`, GitHub #11423 |
| Row 22 | evidence: `mic.py` note confirmed `bug:low` | `LEFTOVER-XFAM-20261217/SUMMARY.md` |
| Row 25 | evidence: #11424 posted. Gap: the qubes-zfs PR is held at re-judge (placeholder `#ISSUE` in its commit message), not posted | `JUDGE-QUEUE/done/EXP-U49-02-FABLE-A2-issue.md`, `JUDGE-QUEUE/verdicts/EXP-U49-02-FABLE-A2-pr.json.prev-20261217T230659Z`, `JUDGE-QUEUE/items/EXP-U49-02-FABLE-A2-pr.json` (22:33Z); action log; GitHub search `repo:QubesOS/qubes-zfs author:faycalbaklouti` = 0 |
| Row 26 | evidence: ENTRY-VMDATA's backup-restore review; L1 is #11358 | `ENTRY-VMDATA-20261217-ver/SUMMARY.md` |
| Row 27 | evidence: ENTRY-UPDATES chain, EXP-U72-ver-N1 confirmed. Gap: five `bug:low` notes | `ENTRY-UPDATES-20261217{,-ver}/SUMMARY.md`, `LEFTOVER-XFAM-20261217/SUMMARY.md` |
| Row 33 | evidence: 06 (c) verdict present, published. Gap: only 03 and 04 on R4.4 remain, not needed | `EXP-U36-06C-20261217/STATUS` and SUMMARY.md; tracker fb7159d6 (`git merge-base --is-ancestor` with origin/main, file list incl. `verdict/VERDICT-GPT-06C.md`) |
| Row 39 | evidence: #11423 | as row 18 |
| Row 46 | evidence: ENTRY-QREXEC L1 duplicate | `ENTRY-QREXEC-20261217-ver/SUMMARY.md` |
| Row 51 | evidence: the two Kicksecure packages are cloned; `icon-pack-dist` was read by Gemini only. Gap says so | `/srv/qubes-lab/repos/{desktop-config-dist,icon-pack-dist}` (origin URLs, FETCH_HEAD 22:06Z), `COVERAGE-A1-UNLISTED-20261217-ver/SUMMARY.md` (precision note 1) |
| Row 59 | evidence: fwupd#11617 | `JUDGE-QUEUE/done/EXP-U48-01-FABLE.md`, GitHub |
| Row 81 | evidence: split-gpg#125 | `JUDGE-QUEUE/done/SPLIT-GPG-11398-PR.md`, GitHub |
| Row 95 | evidence: ENTRY-XEN R4.4 part; EXP-U71-N02 cr2 part refuted | `ENTRY-XEN-20261217-ver2/SUMMARY.md`, `LEFTOVER-XFAM-20261217/SUMMARY.md` |
| Row 96 | evidence: EXP-U72-ver-N1 confirmed | `LEFTOVER-XFAM-20261217/SUMMARY.md` |
| Rows 34, 36, 42, 43 (added 23:55Z) | evidence: ENTRY-GUI-AUDIO chain result. L1, L1b, L2 (with a correction), L3, N1, N2 and N4 are `bug:low`, and N3 is by design; no security impact | aws `ENTRY-GUI-AUDIO-20261217/SUMMARY.md`, `ENTRY-GUI-AUDIO-20261217-ver/STATUS` (blocked: superseded), `ENTRY-GUI-AUDIO-20261217-ver2/SUMMARY.md` and STATUS (done 23:52Z) |
| Row 97 | evidence: gntdev NEW-01 confirmed by Claude, wider scope; why EXP-U70-ver's STATUS says `blocked` | `LEFTOVER-XFAM-20261217/SUMMARY.md`, `EXP-U70-ver/STATUS` |
| Section 2.1 | Rating column now has the five ratings with the old label in brackets; 2 lines added (`qubes-template-kicksecure`, `qubes-template-whonix`); totals note | `COVERAGE-A1-UNLISTED-20261217/SUMMARY.md` (proposed lines and mapping), `-ver/SUMMARY.md` (confirmed) |
| Section 2.2 | same mapping; `anon-connection-wizard` added; the two former gaps are cloned; 23:15 paragraph with the mapping, the clones and the refresh run | as above; aws `ls /srv/qubes-lab/repos` (263 git dirs), `scripts/refresh_repos.sh` (find over every git dir), `R/UPSTREAM-DELTA/20261217T2206Z` |
| Section 3 | note: row 33 covered, all EXP-U36 items have a verdict | row 33 |
| Section 3.1 | row 5 note; new line for rows 1, 3 and 11 (first written as "amd1bm down", corrected at 00:05Z and 00:25Z with the finder and verifier results) | `HW-AMD1BM-20261217/NOTES.md` |
| Section 5 | 23:15 state: 6.6 and 6.1 item closed, EXP-U67-01, EXP-U70-ver STATUS reason, clones and refresh | rows 1, 4, 97; `EXP-U70-ver/STATUS` |
| Section 6 | method bullet for this update | - |
| Section 7 | Status column of all six chains rewritten with results and model counts; ENTRY-XEN's verifier switch and the family caveat for FINDING-01 and LEAD-01; new table of six follow-up lanes | the chains' SUMMARY.md and STATUS on aws; aws2 transcript counts (table below) |

Mapping applied in 2.1 and 2.2, as COVERAGE-A1-UNLISTED-20261217 proposed and its Gemini verifier confirmed. `no code`, `no code for users`, `no boundary`, `no boundary in Qubes` and `covered elsewhere` become `covered (<old label>)`. `tests-hw-setup` becomes `covered (no boundary; not read)`. The four `gap` rows become `covered (gap at 01:30; EXP-U7x and -ver, row N)`, and `icon-pack-dist` becomes `covered (gap (small) at 01:30; EXP-U73, read by Gemini only, row 51)`. All 78 and 46 rows matched one of the seven labels.

## TABLE.md (submission table)

| Where | Change | Evidence |
|---|---|---|
| Title and lead | 102 -> 103 findings (+ENTRY-ADMINAPI L1); 89 -> 90 confirmed; 96 -> 101 reached, 3 -> 2 held, 3 -> 0 open | rows below |
| New paragraph "Update of 17 Dec 23:15 UTC" | what went out and why | action log; done/ records; GitHub |
| Count table | Open 0, Held 2, Submitted 73 (19 on 17 Dec); Mailed early 13 and Fixed 15 unchanged | - |
| "What the orchestrator can do now", items 1 and 2 | 23:15 state: the issue and both PRs went out; the zfs PR is held at re-judge; EXP-U69-01 sent; EXP-U67-01 still held, with the reason the old verdict doesn't count | as rows |
| "How this was checked" | 23:15 sources bullet | - |
| Open | the three rows stay with their 19:40 state and a 23:15 state; a note says they moved to Submitted | - |
| Held: note | two held now | - |
| Held: EXP-U69-01 | 23:15 state appended (sent, moved) | `JUDGE-QUEUE/done/EXP-U69-netback-zc-mail.md` |
| Held: EXP-U67-01 | 23:15 state: still held, revision with the Claude writer (EXP-U67-ver holdfix, Opus 143 and GPT 38, last 22:58Z), the Gemini-fallback verdict doesn't count, the council lane is idle since 15:23Z | `JUDGE-QUEUE/items/...overrun.json`, `JQ-MAIL-XEN-U67-20261217/STATUS`, aws2 counts of EXP-U67-ver and EXP-U67-01-MAIL-COUNCIL-20261217 |
| Submitted: EXP-U69-01 | new row: mail 19:42 and follow-up 22:41:31 with both Message-IDs, LX-01 scope | `JUDGE-QUEUE/done/EXP-U69-netback-zc-mail.md`, `.../EXP-U69-netback-zc-addendum.md`, action log |
| Submitted: ENTRY-ADMINAPI L1 | new row, qubes-issues#11423 | `JUDGE-QUEUE/done/ENTRY-L1-WRITER-20261217.md`; GitHub (open, labels `P: default`, `needs diagnosis`, title "Limited sys-gui can assign dom0 PCI devices to qubes it displays [sec:low]") |
| Submitted: EXP-U49-02 | new row, qubes-issues#11424; PR held | `JUDGE-QUEUE/done/EXP-U49-02-FABLE-A2-issue.md`; GitHub ("`zpool import -a` in dom0 imports a ZFS pool from a qube's volume [sec:mid]") |
| Submitted: EXP-U48-01 | new row, fwupd/fwupd#11617 | `JUDGE-QUEUE/done/EXP-U48-01-FABLE.md`; GitHub ("qubes: Require a PKCS#7 signature on downloaded metadata [sec:low]") |
| Submitted: S16 | new row, qubes-app-linux-split-gpg#125 | `JUDGE-QUEUE/done/SPLIT-GPG-11398-PR.md`; GitHub ("Disallow --trusted-key [sec:low]") |
| Fixed: EXP-U71-F02 | plain-words sentence on the Xen security team's private answer (not quoted, no name) | this lane's brief |
| Not counted: ENTRY-XEN FINDING-02, ENTRY-UPDATES LX-01 | new rows | `ENTRY-XEN-20261217-ver2/SUMMARY.md`, `PRIORITY-ENTRY-XEN-F02-20261217/STATUS`, `ENTRY-XEN-F02-WRITER-20261217/STATUS`; `ENTRY-UPDATES-20261217-ver/STATUS` |
| Advisory mapping: 02/76 zfs | Open -> Submitted (#11424) | as EXP-U49-02 |

First lines on GitHub (anonymous API, 23:1x UTC):

| Item | State | First line of the body |
|---|---|---|
| qubes-issues#11422 | open, 18:28Z | "A compromised qube can get its MMIO requests written into a dom0 RAM page when a PV dom0 on the unreleased qubes-dev kernel serves a VirtIO device for it." (already in TABLE.md since 19:40) |
| qubes-issues#11423 | open, 22:04Z | "An attacker who controls a limited sys-gui can assign dom0's PCI devices to the qubes it displays and change their settings through the Admin API." |
| qubes-issues#11424 | open, 22:20Z | "A compromised qube can write a ZFS pool to its own private volume." |
| qubes-app-linux-split-gpg#125 | open PR, 22:21Z | "A compromised Split GPG client qube can make the backend ultimately trust any key in its keyring for all other qubes that use the backend." |
| fwupd/fwupd#11617 | open PR, 22:50Z | "dom0 accepts firmware metadata from the UpdateVM without a valid signature if the jcat file lists a matching checksum." |
| qubes-zfs PR for #11424 | none on GitHub | not posted (search total 0; no action-log line) |

## Model counts used (aws2 transcripts, finished assistant messages)

| Lane | Models | STATUS |
|---|---|---|
| ENTRY-XEN-20261217 | Opus 5.5 169, Gemini 4 Neon 50 (1 Opus error) | done |
| ENTRY-XEN-20261217-ver | Gemini Neon 59, Carbon 23, Opus 5 (ai-gateway-anthropic) | done, superseded |
| ENTRY-XEN-20261217-ver2 | Opus 5.5 66 | done |
| ENTRY-XEN-F02-WRITER-20261217 | Opus 5.5 91 | done, not submitted |
| ENTRY-QREXEC-20261217 / -ver | Opus 77 / Gemini Neon 42 | done / done |
| ENTRY-VMDATA-20261217 / -ver | Opus 85 / Gemini Neon 16 | done / done |
| ENTRY-ADMINAPI-20261217 / -ver | Opus 97 / Gemini Neon 36 | done / done |
| ENTRY-UPDATES-20261217 / -ver | Opus 119 / Gemini Neon 65 | done / done |
| ENTRY-GUI-AUDIO-20261217 / -ver / -ver2 | Opus 196 / Gemini Neon 50, Carbon 2 (10 Opus errors, last 23:26Z) / Gemini Neon 34 | done / blocked: superseded / done 23:52Z |
| ENTRY-L1-WRITER-20261217 | Opus 5.5 120 | done |
| LEFTOVER-XFAM-20261217 | Opus 5.5 26 | done |
| EXP-U36-06C-20261217 | Opus 5.5 59 (verdict by a separate GPT 6.3 Astra session, outside the transcript) | done |
| COVERAGE-A1-UNLISTED-20261217 / -ver | Opus 23 / Gemini Neon 24 | done / done |
| EXP-U69-ADDENDUM-MAIL-WRITER-20261217 | Opus 5.5 111 | done |
| JQ-MAIL-XEN-U69-ADD-20261217 | Opus 5.5 19 | done |
| EXP-U67-ver | Opus 143, GPT 6.3 Astra 38, Opus 5 (ai-gateway-anthropic), last 22:58Z, 4 transcript files | no STATUS |
| EXP-U67-01-MAIL-COUNCIL-20261217 | Opus 6, last 15:23Z | no STATUS, process alive |
| HW-AMD1BM-20261217 / -ver | Opus 246 / Gemini Neon 39 | done 00:02Z / done 00:22Z |

## Lanes watched after 23:15 UTC

A monitor checked the STATUS files every 10 minutes from 23:12Z, and all of them were done at 00:22Z, before the 3-hour cap. Nothing is left running for this update.

- ENTRY-GUI-AUDIO-20261217-ver (Gemini verifier of the GUI and audio group) stalled in empty fallback turns and got STATUS `blocked: superseded` at 23:30Z. Its replacement, ENTRY-GUI-AUDIO-20261217-ver2 (Gemini 4 Neon, 34 messages), was done at 23:52Z: every lead and note is confirmed, with no security impact. This verification is source only, while the finder's L1 and L3 ran live. Applied to rows 34, 36, 42 and 43 and to section 7 at 23:55Z.
- HW-AMD1BM-20261217 (Opus, 246 messages) was done at 00:02Z. It ran all four checks on amd1bm. Lazy FPU leaks on Zen 5, and eager-fpu=1 removes the leak with no measured cost. XTF is clean on SVM and NPT. The XSA-538 bounds test fails on 4.19.6-7 and passes on 4.19.6-9. Both MSI-X bugs (EXP-U55-01 and -02, already mailed) reproduce on bare metal. Row 11's USB/IP checks couldn't run, because the host has no BMC virtual USB device. Its xHCI passthrough resets match qubes-issues#8322. There is no new security issue and nothing was queued. Five proof folders wait in its lane dir. Rows 1, 3, 5 and 11 and section 3.1 were updated at 00:05Z: the AMD parts of rows 1, 3 and 5 are no longer hardware-only and wait for the verifier, and row 11 stays hardware-only. Its verifier, HW-AMD1BM-20261217-ver (Gemini 4 Neon, 39 messages, with its own live runs on amd1bm), was done at 00:22Z and confirmed every check. Check 1 duplicates #11369 and advisory 77. The MSI-X results duplicate our 17 Dec mails, and the bare-metal race arm has only the resets against a clean control, no serial crash trace. Check 4 is `bug:mid`, reliability, as in #8322. It queued nothing. The rows were updated at 00:25Z.
- COVERAGE-A1-UNLISTED-20261217-ver was already done when this lane started, and its result is applied.

## Points for the orchestrator

- Correction at 00:05Z (18 Dec): at 23:15 I wrote that amd1bm had stopped answering. That was the first of four host resets during HW-AMD1BM-20261217's tests (the xHCI passthrough and the MSI-X race). The host came back each time, and it ended on its stock boot, checked at 23:41Z (its SUMMARY.md, final state). No reset from the workstation is needed.
- ENTRY-XEN FINDING-01 and LEAD-01 were found by Claude, and the valid live verdict is Claude's (ver2). The Gemini verifier agreed, but its live part was invalidated. Both are `bug:low`, so this doesn't touch any submission, but GOAL-AUDIT A3 may count them as same-family.
- The brief gives 22:39 UTC for the EXP-U69-01 follow-up. The done record and the action log say 22:41:31Z, and I used that. The done record also says that the copy in the Sent folder lacks the In-Reply-To header, although the header was transmitted.
- The 57 `icon-pack-dist` files were read by Gemini only (EXP-U73). EXP-U73-ver checked `desktop-config-dist` and the findings. I kept row 51 covered, because the files are static icons and packaging, and the row says so.
- EXP-U67-01-MAIL-COUNCIL-20261217 has a live process (run_lane2.sh) but no transcript write since 15:23Z. The real holdfix work is in EXP-U67-ver.
- The ENTRY-XEN FINDING-02 tracker note and proof folder wait unpublished in `ENTRY-XEN-F02-WRITER-20261217/`.

## Model record

| Step | Model (this lane's transcript) |
|---|---|
| Reading the records, the checks on aws, aws2 and GitHub, the edits to PLAN.md and TABLE.md, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`); no refusal fallback answered |


## Delta of 18 Dec 02:00 UTC (orchestrator's resume note)

Both files were edited in place again (01:55 to 02:05 UTC). Fresh backups: `PLAN.md.prev-20261218T0200Z` and `TABLE.md.prev-20261218T0200Z`; the `.before-COVERAGE-UPDATE-20261217-B` copies were left as they were. Before the upload, both live files still had my 00:25Z hashes (947e5b9c..., d9d6b1fc...), so no other lane's edit was overwritten. After the upload, PLAN.md is 5c6036bc... and TABLE.md d5b34cb8..., the same as my working copies. No row was deleted and no rating changed. TABLE.md gains 2 rows (forum guides #3354 and #13749), and every table keeps one column count (checked).

Each of the five facts was checked against its record before it was written:

| # | Fact | Checked in |
|---|---|---|
| 1 | QubesOS/qubes-zfs#5 opened 23:14 UTC, tree 9ace9833, signed; CI failure was the runner's registry lookup | GitHub anonymous API (open, created 23:14:02Z, by faycalbaklouti, head f84a0cfc, title "Skip qube volumes in zpool import [sec:mid]"); tracker `ops/completion-2026-12-12/ACTIONS.md` line 1060 (copy synced 00:54Z; the orchestrator's line 1075 is in its live copy); `R/EXP-U49-02-FABLE-A2/SUMMARY.md` section "CI failure on QubesOS/qubes-zfs#5", STATUS done |
| 2 | Forum notes for 35168, 3354 and 13749 drafted, the user posts them | `R/FORUM-GUIDE-ADVISORIES/FORUM-{35168,3354,13749}.md`, NOTES.md (writer claude-opus-5-5, council GPT 6.3 Astra), STATUS done; tracker `work/FORUM-GUIDE-ADVISORIES/` lists all three. #19141 is the fourth live-captured guide and got no note, because the guide already warns about its GUI method (NOTES.md) |
| 3 | EXP-U67-01 writer is now EXP-U67-MAIL-REV-20261217; report unsent | `R/EXP-U67-ver/STATUS` (superseded: 39 GPT 6.3 Astra and 168 Claude Opus messages); `R/EXP-U67-MAIL-REV-20261217/` STATUS ("blocked: lane in progress (run 5 resumed 01:31:05Z); mail not yet written or queued"), NOTES.md, planned/ empty; aws2 count: claude-opus-5-5 77 (errors: 3, ai-gateway-anthropic 1), last 01:35Z; exit.code 0, ended.at 01:37:24Z; no U67 item in JUDGE-QUEUE/items |
| 4 | HW-AMD1BM published, no new security finding | tracker ba67de83e (ancestor of origin/main, 01:36:40Z, "findings: write up hw-amd1bm-20261217"): docs/audits/amd-zen5-bare-metal-2026-12-17.md, six proofs/ folders, one advisory 02 file |
| 5 | qubes-core-admin#1046 and #1047 are performance PRs, no TABLE row | grep of both files: no row names them; none added |

Changed rows:

| File | Where | Change | Evidence |
|---|---|---|---|
| TABLE.md | Title, lead | updated 18 Dec 02:00 UTC; 103 -> 105 findings, 90 -> 92 confirmed (the two new forum guides counted like #35168: live capture plus the tracker's review passes), 101 reached, 2 -> 4 held, 0 open | rows below |
| TABLE.md | New paragraph "Update of 18 Dec 02:00 UTC" | what moved and why, the 23:15 counts kept | facts 1 to 5 |
| TABLE.md | Count table | Held 2 -> 4 | Held section |
| TABLE.md | "What the orchestrator can do now" item 1 | 02:00 state: the zfs PR is posted, CI failure not ours | fact 1 |
| TABLE.md | Item 2 | 02:00 state of EXP-U67-01 | fact 3 |
| TABLE.md | Item 3 | the forum question dropped, with the reason (user decision of 17 Dec) | fact 2 |
| TABLE.md | "How this was checked" | 02:00 sources bullet | this table |
| TABLE.md | Open: EXP-U49-02 | 02:00 state appended | fact 1 |
| TABLE.md | Held: note | four held, the 23:15 count kept | Held rows |
| TABLE.md | Held: EXP-U67-01 | 02:00 state appended: EXP-U67-ver superseded, current writer EXP-U67-MAIL-REV-20261217, report unsent | fact 3 |
| TABLE.md | Held: forum guide #35168 | "Held: drafted, waiting for the user to post it (user decision, 17 Dec)"; "User decision: post or keep" replaced, and the row says so | fact 2 |
| TABLE.md | Held: forum guides #3354 and #13749 | new rows, same hold reason, finding from the tracker advisory 03/02 and the drafts | fact 2; advisories/03-community-vpn-guides-leaks/02 (Trace 45) |
| TABLE.md | Submitted: EXP-U49-02 | 23:15 text kept as "23:15 state"; 02:00 state: PR #5 posted, the row is reached with issue and PR | fact 1 |
| TABLE.md | Advisory mapping 02/76 zfs | adds QubesOS/qubes-zfs#5 | fact 1 |
| TABLE.md | Advisory mapping 03/01 and 03/02 | "Held: needs the user" -> drafted notes wait for the user; why #19141 got none | fact 2 |
| PLAN.md | New paragraph "Update of 18 Dec 02:00 UTC" | no rating change; six rows touched | facts 1 to 4 |
| PLAN.md | Row 1 | gap: EXP-U67-01 writer and state; AMD results published | facts 3, 4 |
| PLAN.md | Row 25 | evidence: QubesOS/qubes-zfs#5; gap: none, 23:15 state kept, CI note | fact 1 |
| PLAN.md | Rows 50 and 91 | evidence and gap: the three forum notes, held for the user | fact 2 |
| PLAN.md | Section 3.1, line for rows 1, 3, 11 | published in ba67de83e | fact 4 |
| PLAN.md | Section 5 | 02:00 state paragraph (EXP-U67-01, forum notes) | facts 2, 3 |
| PLAN.md | Section 7, HW-AMD1BM line | published in ba67de83e | fact 4 |

Point for the orchestrator: EXP-U67-MAIL-REV-20261217 exited (code 0, 01:37:24Z) with its provisional STATUS still saying the lane is in progress and nothing in planned/. It may need a resume, or it ended early.

Model record for the delta: checks, edits and this section by Claude Opus 5.5 (`anthropic/claude-opus-5-5`); no refusal fallback answered.
