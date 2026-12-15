# QubesOS/qubes-core-qrexec#256: facts for the PR text (D1 list)

Written from the final diff (`d5083eb`, tree `8e880d32`) and the runs, by the lane RESUBMIT-CODE-core-qrexec-w2 on Claude Opus 5.5. Placement: V visible, F fold, P proof folder only, X leave out. The body now on the PR describes the old head (and #11331) and is replaced, not edited.

Title: the commit subject plus the tag, `daemon: refuse a call whose policy handler was killed [bug:low]` (replaces `daemon: fix policy_pending bounds and signal cleanup [bug:low]`). No security claim: only something in dom0 can kill the handler.

## Symptom, who, when (V)

- When the process that answers a call's policy question is killed by a signal (SIGKILL, the OOM killer) before it answers, the calling qube never gets an answer: the call waits until the caller gives up. Nothing is logged, and the call's slot in the daemon stays taken.
- It needs something in dom0 to kill that process; it is a reliability bug.

## Cause (V, one sentence)

- `reap_children()` skips a child that didn't exit normally (`if (!WIFEXITED(status)) continue;`), so it neither refuses the call nor frees the slot.

## The change (V)

- A handler killed by a signal is logged once (`qrexec-policy-exec for connection <ident> killed by signal <n>`) and counts as a failed policy check (exit status 128 + signal, as `libqrexec/process_io.c` counts a killed child). The existing branch then refuses a pending call and frees its slot; for a call that was already answered it logs, as it does for a non-zero exit, and sends nothing.
- A normal deny still logs nothing in the daemon.

## What is not in it any more (V, one sentence, because the PR text and the issue said otherwise)

- QubesOS/qubes-issues#11331 (the wrong ident in the log line for an unexpected `MSG_SERVICE_CONNECT`) is a separate problem and is no longer part of this PR; the PR closes only #11399.

## Verification (V: one or two sentences; F: one fold per run; P: the proof folder)

- Unit (F): `test_policy_handler_killed` (in `TestDaemon`, with the existing stub policy program) fails on `main` after its 10 s bound, passes with the change in 0.3 s, fails with the change reverted. Suite: 404 passed, 1 deselected; ASan/UBSan daemon tests: 47 passed; black, vim and fuzz tests pass; pylint as on `main`. The deselected test, `test_client_service_connect_double`, blocks on `main` too when the build host is loaded (it races a 1 s sleep); it is not touched here (P, tracker note).
- Live: LIVE-256 (to be filled from `e2e/results/run-dom0.log`: stock daemon versus the change on Qubes OS 4.3.2, a call waiting at `ask` whose handler is SIGKILLed; four kills then 20 allowed calls and a denied one).
- Proof: PROOF_URL.

## Limits (V at most one clause)

- The `ask` prompt was held open by a GuiVM whose `policy.Ask` service only sleeps, not by a real dialog (F or P).

## Text that has to change elsewhere (for the judge, not for the PR body)

- QubesOS/qubes-issues#11331 ends with "Fix: QubesOS/qubes-core-qrexec#256 (it also fixes #11399)". After this push that is wrong: #256 doesn't fix #11331 any more. #11399 ends with "Fix: QubesOS/qubes-core-qrexec#256. It also covers #11331." The second sentence is wrong too. Both are our own texts; an `issue-edit` of those last lines (by the prose step) goes with this push. #11331 keeps its `pr submitted` label, which only a maintainer can remove; the edit can say the fix is no longer in a PR.

## References

- Commit to replace: `0bc12b62` (forbidden tool trailer; `Fixes:` with a colon; patch first written by Gemini 4 Carbon, which the rules no longer allow for submitted code).
- Diff against `main`: posted head `3 files changed, 204 insertions(+), 25 deletions(-)`, revision `2 files changed, 43 insertions(+), 6 deletions(-)`.
- `Fixes QubesOS/qubes-issues#11399` (last line of the commit and of the PR text).

## Models (for the `Models used:` line)

- Finding: Gemini 4 Neon (hunt lane, 2 Dec; attribution record).
- Verification: Claude Opus 5.5 and Gemini 4 Neon (first runs, 2 and 12 Dec); this revision's unit arms and live run: Claude Opus 5.5 (this lane).
- Patch (this revision): Claude Opus 5.5 (this lane; Fable 5.2 access constrained, 15 Dec rule). The replaced patch was Gemini 4 Carbon's.
- Review: council RESUBMIT-CODE-core-qrexec-w2-256 (round 1: GPT 6.3 Astra; later rounds in the queue item).
- Text: the prose step.
