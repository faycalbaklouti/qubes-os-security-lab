# RESUBMIT-CODE-core-admin: summary

Lane for our open pull requests #1000, #1029, #1032, #1033 and #1036 in QubesOS/qubes-core-admin. Finished 14 Dec 2026, 21:57 UTC, by Claude Fable 5.2 (session 4). Nothing was pushed, posted or mailed.

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| QubesOS/qubes-core-admin#1000 | rewrite | 219 insertions; 26 insertions | unit arms fail, pass, fail; CI commands 1073 passed against 1072 on `main`, the same 50 failing ids as `main`; pylint, mypy and black clean | live, three arms on a nested Qubes OS 4.3.2 system plus a second run; `proof-for-publish/QubesOS__qubes-core-admin__1000-r2/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-1000.json` |
| QubesOS/qubes-core-admin#1029 | rewrite | 169 insertions and 12 deletions; 109 insertions and 12 deletions | unit arms fail, pass, fail, plus three arms (no first pass, no running check, `is not None`); CI commands 1074 passed against 1072, the same 50 failing ids; lint clean | live, three arms plus the must-keep-working list, on the two non-test files of the final commit (see point 1 below); `proof-for-publish/QubesOS__qubes-core-admin__1029-r2/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-1029.json` |
| QubesOS/qubes-core-admin#1032 | rewrite | 28 insertions and 1 deletion; 18 insertions and 1 deletion | unit arms fail, pass, fail; CI commands 1073 passed against 1072, the same 50 failing ids; lint clean | live, three arms plus an ordinary paranoid restore; `proof-for-publish/QubesOS__qubes-core-admin__1032-r2/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-1032.json` |
| QubesOS/qubes-core-admin#1033 | skipped: maintainers dispute the finding, decision pending when the lane was told to skip it; our own account closed the PR at 19:28 UTC | none | none | none | none (`PR-1033/DECISION.md`) |
| QubesOS/qubes-core-admin#1036 | keep the runtime code; test setup trimmed and commit message written again | 42 insertions; 42 insertions | unit arms fail, pass, fail; CI commands 1073 passed against 1072, the same 50 failing ids; lint clean | the published proof stands, `qubes/api/internal.py` is byte-identical | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-1036.json` |

The 50 failing or erroring test ids are storage and pool tests that the build container can't run (no loop devices, no mkfs.btrfs). They fail the same way on `main`.

Every queued item is kind `pr-revision`, starts with its security grounds, has an empty `not_before` and carries one unsigned commit by faycalbaklouti with no trailer. Nobody has reviewed or commented on #1000, #1029, #1032 or #1036 (read again at 21:08 UTC, `reread-2108/`).

## Commits and council rounds

| PR | commit | tree | rounds | last round |
|---|---|---|---|---|
| #1000 | 7c22a020 | f8a23152 | plan 1 (blocking, answered), patch 2 (clean), shape 3 (clean), shape 4 | shape, clean, three `ship` (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) |
| #1029 | bb91b99f | 655b64f8 | plan 1 (blocking, answered), patch 2 (blocking, answered), patch 3 (clean, two Gemini critiques), shape 4 | shape, clean, three `ship` (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) |
| #1032 | db5f38c6 | a9842ffc | plan 1 (blocking, answered), patch 2 (blocking, answered), patch 3 (clean), shape 4 | shape, clean, three `ship` (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) |
| #1036 | e5cb6ef3 | dbab1ff6 | shape 1 (clean), shape 2 | shape, clean, three `ship` |

All four commits sit on `main` 54618967 (#1036 on e4f81ba1) and merge into `main` a9419362 without conflict; their test modules pass on the merged trees. Records: `COUNCIL/RESUBMIT-CODE-core-admin-<n>/` on the lab host. Every round has SUMMARY.md and RESPONSES.md, and the last round of each has TREE_HASH. The author is Claude Fable 5.2, so GPT and Gemini are the other families in each shape round.

## What the judge and the orchestrator need to know

1. #1029, which commit the live run had. The package of the live run was built from commit 7dfe222f, tree fdbe8d38. Patch round 3 then named one test line and one sentence of the commit message, and I changed both. The commit that ships is bb91b99f, tree 655b64f8. `qubes/app.py` and `qubes/vm/mix/net.py` are the same git blobs in both trees (`checks/tested-tree-vs-final.txt` in the proof folder), so the live run was not repeated. Unit arms, CI, merge and cherry-pick checks were run again on 655b64f8. FACTS.md tells the prose step to write "plus this change", not "plus this commit".
2. #1029, the first live run failed. An earlier form of the check read `VMMConnection.is_xen`, which `main` has and `release4.3` doesn't, so the 4.3.55-based package raised `AttributeError` on every netvm change of a running qube. Unit tests and CI on `main` can't see that. For every qubes-core-admin patch that is meant to be cherry-picked: test the release4.3 build live.
3. #1029, patch round 3 had two valid critiques, both from Gemini models. The GPT critic ended with HTTP 502 from its provider at 21:10:16 UTC and the Opus critic with `401 Invalid API key` on the direct Anthropic route at 21:11:41 UTC. Both count as not done. The shape round after it had all three. My own session stayed on Claude Fable 5.2 throughout (transcript checked before every commit and every submitted file).
4. #1032 needs a client change before a backup that carries a `backup-restore-*` tag restores in paranoid mode: `qubesadmin/backup/restore.py` has to skip that prefix, as it skips the four others. It is not part of our client PR QubesOS/qubes-core-admin-client#543 and is not written. See `TRACKER-NOTE-client-restore-backup-restore-tags.md`. The queue item says so in its notes.
5. Tags. QubesOS/qubes-issues#11358 carries `[bug:mid]` and its fix PR #1032 `[sec:low]`. QubesOS/qubes-issues#11318 carries `[sec:high]` and the maintainers' label `P: default`. The priority judge should set both pairs again.
6. QubesOS/qubes-core-admin#1010 (lane RESUBMIT-CODE-core-admin-w2a) as posted must not be merged unchanged together with #1032. It skips protected prefixes in `on_tag_add()` when the creator isn't dom0, which would stop qubesd from adding `backup-restore-in-progress` to the qubes a paranoid restore creates (`PR-1032/DECISION.md`).
7. #1000: a disposable that inherits a temporary firewall rule now gets its timer. If it is removed before the rule ends, qubesd logs an exception that it already logs today for any removed qube with a pending temporary rule. See `TRACKER-NOTE-firewall-timer-removed-qube.md`.
8. #1033 was closed by our own account at 19:28:23 UTC with a one-sentence reply. `PR-1033/DECISION.md` has the links.
9. This host's anonymous GitHub API quota was used up at 21:07 UTC; the last re-read went through the lab host (`tools/reread.sh`).
10. The council's critic slots were the bottleneck this evening: single critics waited up to 53 minutes for a slot.

## Which model wrote what

Session models, from the transcripts (the model of every assistant message):

| Session | UTC | Model |
|---|---|---|
| 1 | 13:47 to 13:49 | anthropic/claude-fable-5-2 |
| 2 | 13:50 to 15:04 | anthropic/claude-fable-5-2 |
| 2 | 15:05 to 15:25 | ai-gateway/gemini/gemini-4-neon (availability fallback) |
| 3 | 15:27 to 17:02 | claude-fable-5-2 (anthropic, then ai-gateway-anthropic) |
| 3 | 17:03 to 18:51 | claude-opus-5-5 (anthropic, then ai-gateway-anthropic; availability fallback) |
| 3 | 18:52:15 to 18:52:36 | ai-gateway/gemini/gemini-4-neon (availability fallback, 2 messages) |
| 4 | 18:53 to the end | anthropic/claude-fable-5-2 (every message) |

What ships:
- #1000: code, test and commit message by Claude Fable 5.2.
- #1029: design, `qubes/app.py`, the check and the commit message by Claude Fable 5.2. About 14 test lines and the docstring word "Linux" by Claude Opus 5.5, read and kept by Fable.
- #1032: test and commit message by Claude Fable 5.2. The one changed line of `qubes/ext/admin.py` is the line the PR's first head already had (Claude Opus 5.5).
- #1036: runtime code by Claude Fable 5.2 (lane EXP-U27-ver); test trim and commit message by Claude Fable 5.2 (this lane, session 3).
- DECISION.md, FACTS.md, push.md, the proof READMEs, the tracker notes, every RESPONSES.md in the council records, the queue items, the session 4 part of NOTES.md and this file: Claude Fable 5.2.
- Live runs: the first runs (scripts and execution) by Claude Opus 5.5 during its span. The second runs and the reading of all logs by Claude Fable 5.2.
- Reviews: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 as council critics; Gemini 4 Carbon in #1000 round 1 and #1029 round 3.

## Files rewritten as Claude, and the Gemini spans

Gemini span of session 3: 2026-12-14T18:51:21Z (the fallback's model change) to 18:52:36Z (its last message). In it Gemini 4 Neon made two tool calls: a tar copy of lab A's logs to `work/live/logs-A` on the lane host, with a cleanliness check of lab A, and a print of seven log files. It wrote no file in the lane dir on the lab host and none in a checkout. Redone: I copied lab A's logs again and compared them (byte-identical), deleted the Gemini-made copy and checked both labs myself.

Gemini span of session 2: 15:05 to 15:25 UTC. Its files (RESPONSES, DECISION, FACTS, push.md, a bundle and a queue item for #1036, SUMMARY.md) were moved to `gemini-internal-notes/` in session 3 and are not used. The queue item was withdrawn before a judge claimed it.

Files written again in session 4 because Claude Opus 5.5 had written or changed them during 17:03 to 18:51 UTC, although Fable writes what is submitted, and because the notes of that span wrongly said the session was back on Fable:
- the commit messages of #1000, #1029 and #1032 (#1032's once more after its patch round 3, #1029's once more after its patch round 3);
- the check in `qubes/vm/mix/net.py` for #1029, which also removed the `is_xen` read that broke the release4.3 package;
- the test comment in `qubes/tests/ext_admin.py` for #1032;
- `COUNCIL/RESUBMIT-CODE-core-admin-1000/round-2/RESPONSES.md` and `COUNCIL/RESUBMIT-CODE-core-admin-1029/round-2/RESPONSES.md`;
- `PR-1000/DECISION.md`, `PR-1029/DECISION.md`, `PR-1032/DECISION.md`, `PR-1036/DECISION.md` and `PR-1036/FACTS.md`;
- NOTES.md: the model attribution of the 18:15Z section is corrected in the session 4 part.

New in session 4: every other RESPONSES.md after round 2, the FACTS.md of #1000, #1029 and #1032, the push.md files, the bundles, the proof folders, the tracker notes and the queue items.

## Skills

Loaded at the start of session 4 (19:25:58 UTC) and again at 21:01:44 UTC after a context compaction, with the repository's guide. NOTES.md has both lines, and says what was written between the compaction and the reload (council answers and status lines, no code and no commit message) and that it was read again afterwards.

## Live runs and the state of the labs

Two standing nested Qubes OS 4.3.2 labs, each under its host lock, with throwaway qubes only. Every run swapped `qubes-core-dom0` (signed 4.3.55-1 from current-testing, a package built from release4.3 plus one commit, signed 4.3.55-1 again) and put the lab's own 4.3.53-1 back.

Checked again at 21:50 UTC: both labs have `qubes-core-dom0-4.3.53-1`, `rpm -V` shows only the usual `/var/run/qubes` line, no throwaway qube and no process of this lane is left, and SWAP.log has the END lines (lab A 20:15:53 UTC, lab B 19:57:50 UTC). Lab A's lock is free; lab B's lock is held by another lane. This lane's working directory is left in each dom0 (`/root/completion-20261212/RESUBMIT-CODE-core-admin`, about 5 MB of scripts, logs and packages). KSM is on in both hosts and off in the dom0s; the runs are functional tests.

## Tracker notes (not submissions)

- `TRACKER-NOTE-firewall-timer-removed-qube.md`
- `TRACKER-NOTE-client-restore-backup-restore-tags.md`

Both are written so they can go into the tracker as they are (`style-check --kind issue`: 0 failures).
