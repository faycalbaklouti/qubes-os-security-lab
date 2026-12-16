# QubesOS/qubes-core-admin#1016: decision

Decision: **reuse the earlier rework, split it into the fix and a tests commit, new title** (kind `pr-revision`). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026.

## The PR today

"qubes.GetDate, qvm-sync-clock: add lock and timeout [bug:mid]", head d70e16bf, two commits (+184 -5) written by Gemini 4 Carbon (attribution.json): a lock with a polling loop and a second timeout, a 20 s time limit, a dom0-clockvm workaround, and a 134-line test module. No review or comment by a person.

## The code

The held rework of lane RESUBMIT-CODE-core-admin-w2b (commit 074da490 on main 54618967, tree 8e99ab47, +118 -1) still matches: main hasn't touched the five files. Its scripts and tests were written by Claude Fable 5.2 (attempts 1-3) and its skip condition and message by Claude Opus 5.5 (attempts 4 and 7); the lane's Gemini 4 Neon turns wrote only notes (NOTES.md of this lane, transcript check). It drops the lock (new machinery that serialises normal calls), the dom0-clockvm workaround (a qubesadmin bug, a tracker note of that lane) and keeps only the time limit, which is what I would write: each script owns the one client it waits for, and they share no module.

| Commit | What |
|---|---|
| 1c64fea5 `Stop waiting for a clockvm that never answers` | `qubes-rpc/qubes.GetDate`, `qvm-tools/qvm-sync-clock`, the rework's message |
| 6fdc4cb8 `tests: check that qubes.GetDate and qvm-sync-clock time out` | `qubes/tests/rpc_getdate.py`, its `load_tests` and `%files` lines (need the fix) |

Tree 8e99ab47c6b7a3ba9fb8089619dd075f93744a87. `git diff --shortstat`: PR head 5 files changed, 184 insertions(+), 5 deletions(-); this branch 5 files changed, 118 insertions(+), 1 deletion(-).

## Proof

The live run of 14-15 Dec (lane RESUBMIT-CODE-core-admin-w2b) installed scripts with the sha256 of this tree's files (ab723018..., 901a5522...). Its README was held for one Gemini-matching line, so this lane wrote a new page from the raw logs (proof-for-publish/QubesOS__qubes-core-admin__1016-r2), with CI per commit and unit arms. No new live run.

## Kind, title, reply

`[bug:mid]` kept (availability only; GPT 6.3 Astra agreed in plan round 1). New title `Stop waiting for a clockvm that never answers [bug:mid]`. No reply: nobody asked.
