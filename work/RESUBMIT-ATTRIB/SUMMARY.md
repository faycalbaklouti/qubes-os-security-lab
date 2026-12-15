# RESUBMIT-ATTRIB: which models did each step of our 240 open issues and PRs

attribution.json covers all 240 open items. Every step either names the models that did it or says unknown with the reason. 35 items are fully attributed: each step that applies has at least one model backed by a record, and their original text and commit are known. The gaps are almost all in items opened before 12 Dec. Nothing recorded which session found, wrote or opened those, so their finding, original body and original commit are unknown.

## Coverage

| Step | Items with at least one attributed model |
|---|---|
| finding | 50 of 240 |
| verification | 204 of 240 |
| patch | 43 of 147 PRs |
| review | 127 of 240 |
| text | 213 of 240 (184 items, counting those with no attributed text at all, also say "unknown (original)": the text at creation is not known) |

By when the item was opened:

| Opened | Items | Fully attributed | finding | verification | patch | review | text |
|---|---|---|---|---|---|---|---|
| 2-7 Dec (before any session record) | 19 | 0 | 4 | 14 | 0 of 12 | 13 | 18 |
| 9 Dec to 12 Dec 06:42 (first orchestrator) | 146 | 1 | 2 | 130 | 12 of 84 | 72 | 129 |
| 12 Dec 06:42-22:07 (completion pass) | 49 | 14 | 22 | 34 | 9 of 29 | 18 | 40 |
| 13-14 Dec (judge queue, aws2 lanes) | 26 | 20 | 22 | 26 | 22 of 22 | 24 | 26 |

96 PRs also carry "the original commit was written by an unrecorded session".

## Most common gaps

| Gap | Items | Why |
|---|---|---|
| finding, opened 9-12 Dec | 144 | The 9-11 Dec expansion passes recorded findings by advisory and internal ID, not by item, and the orchestrator that posted them logged no per-item actions. |
| original title and body | 184 | Same reason. Items opened 2-7 Dec predate every session record (9 Dec 01:33 UTC). For 9-12 Dec items, `unknown` lists the sessions active at that minute as unconfirmed candidates. Usually that is the root orchestrator "Expanding Qubes security lab and verification passes" (Gemini 4 Carbon 70%, Gemini 4 Neon 23%, Gemini 4 Hydrogen 5%, Kimi K3.1 Pro 1%). |
| original commit (PRs) | 96 | Same reason. For 19 PRs the branch is checked out in a run folder. 7 of these folders belong to a named prep session and are attributed. The rest are in `pr-open-20261204` (4 Dec) or in folders no session brief names. |
| review | 113 | No judge-queue record, judge edit or review lane covers these items. The judge queue started on 12 Dec. |
| finding, opened 12 Dec | 27 | The posting lane is known, but no record names the finder. |
| finding, opened 2-7 Dec | 15 | No session records exist from before 9 Dec. 7 of these are third-pass findings (#999, #1000, #704, #714, #11318, #11319, #11321; IDs H05A-01/02, H12-01/02/03). Ledger 08 records their lane IDs but, by its own note, not the models; hunters and verifiers were paired across Claude and Gemini. |
| edits and pushes with no actor | 43 entries | ACTIONS.md rows (2026-12-12 07:59 to 2026-12-13 01:24 UTC) that changed an item but name no lane or judge. |
| lanes with no session record | 11 items | JQ-L5b (7 items, body edits on 13 Dec 02:12-02:38) and JQ-IF2 (2 PRs opened 13 Dec 00:51-00:52) ran after the OpenCode export (12 Dec 22:07) and before the first omo-local audit session. EXP-U25 (finder of qubes-dist-upgrade#26 and qubes-issues#11413) has no session record either. None of the three names its model in SUMMARY.md. |

Lanes that were still running at the OpenCode export cut-off (EXP-U14 to EXP-U24, IF1-IF8, R1-R3) have counts for their first messages only. Each such entry carries a note, plus the lane's own model statement where its SUMMARY.md has one.

## What the rework should know

- 46 items have Gemini-written parts in their historical patch or text (47 text entries, 11 patch entries). Examples: EXP-U23-ver ran 89% on the Gemini 4 Neon refusal fallback, and its planned patch and body became qubes-core-admin#1032/#1033 and qubes-issues#11414. L8 (Gemini 4 Carbon) wrote body edits on builder and boot PRs. The rework's Fable and Opus rewrites replace these.
- One Kimi K3.1 Pro entry: linuxboot/heads#2280 text (B2D-pub, 41% Kimi).
- The 9 Dec root orchestrator sent 17 of its 1,340 messages to Kimi K3.1 Pro through an OpenRouter route (`ai-gateway/openrouter/moonshotai/kimi-k3.1-pro:nitro`). That is under 3%, so it appears in no line, but OpenRouter is outside the approved providers.
- Items that fix a user-reported issue (the IF lanes, and qubes-manager#487 for qubes-issues#5554) carry a finding entry "none (problem reported by a person)". The line leaves that part out.
- Models under 3% of a session are listed per item in `dropped_under_3pct`. The only case: L8's one-message Opus 5.5 polish session, 0.2% of lane L8 (14 items).

## Method

Shares count assistant messages per model in each session. aws2 transcripts were counted from `message_end` events with role `assistant`, because each message repeats its `"model"` field in about four events. The steps come from these joins:

| Source | Gives |
|---|---|
| JUDGE-QUEUE items and done/held records | lane, planned patch and body files (the folder they sit in), `verified_by`, proof URL, judge name and omo task IDs, second-family review lanes |
| ACTIONS.md (actor parsed from each row) | who opened, edited or pushed each item on 12-14 Dec |
| proof folders on aws | the lane folder that produced each `proofs/<name>` named in an item's README head or judge-queue entry |
| PR head branches in 9-11 Dec git worktrees | the prep and review sessions whose brief names that folder |
| tracker ledgers 07 and 09, advisory review fields | documented models for second-pass (per claim) and fourth-pass (Gemini 4 Neon) findings |
| lane SUMMARY.md | quoted model statements where no session record exists (7 lanes) |
| session metadata | OpenCode (633), omo-local (97 audit sessions of 271; the rest are other projects), aws2 transcripts (114 files) |

Each entry in attribution.json carries `basis` (the record that ties it to the item) and `evidence` (session-counts, self-report, document or person). Time-overlap leads appear only as `unconfirmed_candidates` under `unknown`, never in `steps` or `line`.

## Hand check of 10 items

| Item | Line | Lane-folder evidence | Verdict |
|---|---|---|---|
| [QubesOS/qubes-core-admin#1033](https://github.com/QubesOS/qubes-core-admin/pull/1033) | finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Gemini 4 Neon and Claude Fable 5.2, review by Claude Opus 5.5, text by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2. | judge record EXP-U23-ver-04 (judge JQ-EXP-U23-ver, st_01a2735c, Opus 5.5); ACTIONS: "verifier commit + RPM spec line"; EXP-U23-ver SUMMARY: survey on Fable 5.2, everything else incl. planned drafts on the Gemini 4 Neon refusal fallback | agrees |
| [QubesOS/qubes-core-admin#1036](https://github.com/QubesOS/qubes-core-admin/pull/1036) | finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5. | EXP-U27 SUMMARY: all steps on claude-opus-5-5; EXP-U27-ver SUMMARY: claude-fable-5-2, no fallback; done record names judges st_01a27402, st_01a2740c, st_01a27428 and the second-family review EXP-U27-PR-GEMINI-REVIEW (aws2, Gemini 4 Neon) | agrees |
| [QubesOS/qubes-doc#1787](https://github.com/QubesOS/qubes-doc/pull/1787) | finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Opus 5.5, review by Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5. | judge-queue item: patch file in EXP-U28/patches, body in EXP-U28-ver/planned, verified_by "EXP-U28-ver (anthropic/claude-fable-5-2)"; JQ-EXP-U28-DOC SUMMARY: "Judge model: anthropic/claude-opus-5-5" | agrees |
| [QubesOS/qubes-manager#487](https://github.com/QubesOS/qubes-manager/pull/487) | finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5. | judge-queue notes and EXP-U14-VER-R2 SUMMARY: the bug is qubes-issues#5554 (marmarek, R4.0), found again by EXP-U14; EXP-U14-VER-R2 transcript all Opus 5.5 | agrees; EXP-U14 count is cut off by the export (35 Carbon messages) |
| [QubesOS/qubes-core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254) | finding by Claude Fable 5.2, verification by Claude Opus 5.5 and Gemini 4 Carbon, patch by Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5. | EXP-U1-sub brief: judged findings "from EXP-U1 + EXP-U1-ver"; EXP-U1 session Fable 5.2; EXP-U1-ver session "verify EXP-U1 findings live" Gemini 4 Carbon; R1-254-REWORK SUMMARY: claude-opus-5-5 only; ACTIONS: JQ-R1-254-REWORK pushed it | agrees |
| [Whonix/whonix-firewall#23](https://github.com/Whonix/whonix-firewall/pull/23) | finding by Gemini 4 Neon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2. | EXP-U15-ver SUMMARY: "Verifier: anthropic/claude-fable-5-2 (direct), separate from the audit lane (Gemini 4 Neon)"; judge JQ-EXP-U15-ver = st_01a2700d (Opus 5.5) | agrees |
| [QubesOS/qubes-core-qrexec#263](https://github.com/QubesOS/qubes-core-qrexec/pull/263) | finding by unknown, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5. | ADV20-REMOTEVM SUMMARY: "All parts of this lane ran on anthropic/claude-fable-5-2"; done record "Judge: JQ-ADV20-REMOTEVM" (st_01a272b4, Opus 5.5); finding is advisory 20 from a pass before 9 Dec | agrees; finding unknown |
| [QubesOS/qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200) | finding by unknown, verification by Claude Opus 5.5, patch by unknown, review by Claude Opus 5.5, text by Claude Opus 5.5 and unknown (original). | proofs/QubesOS__qubes-gui-daemon__200 sits in L2-e2e-gui (L2 sessions, Opus 5.5); ACTIONS: "JQ3-L2a clarity edit ... #200 body" (JQ3-L2a, Opus 5.5); opened 11 Dec by an unrecorded session | agrees; original text, patch and finding unknown |
| [QubesOS/qubes-core-admin#1010](https://github.com/QubesOS/qubes-core-admin/pull/1010) | finding by unknown, verification by Claude Opus 5.5 and Gemini 4 Carbon, patch by Claude Opus 5.5, review by Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Opus 5.5 and unknown (original). | branch fix/tag-created-vm-with-protected is checked out in expansion-20261209/upstream-prs-wave23/ready/, the folder of "Prepare & CI-verify all remaining QubesOS PR branches" (Opus 5.5) and of three named branch reviews (Opus 5.5, Gemini 4 Carbon); L1 proof (Opus 5.5); second-pass claims XSW-01/02 reviewed by Opus 5.5 (after a Fable refusal) and Gemini 4 Carbon | agrees; the diff may predate the branch session |
| [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331) | finding by Gemini 4 Neon, verification by Gemini 4 Neon, review by Claude Opus 5.5, text by Claude Opus 5.5 and unknown (original). | advisory 28 lists W2-4-01..08; ledger 09: fourth-pass hunt lanes and hostile verifiers "ran on gemini/gemini-4-neon"; edits by TR-issues, CL-qi, SPLIT and CJ-256 (all Opus 5.5) | agrees; original body (2 Dec) unknown |

## This lane

| Step | Model |
|---|---|
| reading inputs, joins, attribution, hand check, this summary | Claude Opus 5.5 (all assistant messages in /srv/lanes/RESUBMIT-ATTRIB/out.jsonl; no refusals, no fallback, no other model) |

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-14 14:09 UTC

Read-only: nothing was posted, edited, pushed or mailed, no subagents were started, and nothing went to Matrix. Inputs were copied from aws into /srv/lanes/RESUBMIT-ATTRIB/work on aws2.
