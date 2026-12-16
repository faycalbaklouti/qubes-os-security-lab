# PREJUDGE-20261216-0708-4: summary

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5; all 110+ assistant messages of this session's transcript are that model). I wrote none of the judged code or text, and I changed no item, body, bundle or other lane's file. I made no claim and ran no council round. Skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (07:12Z). The final live read through the anonymous GitHub API was at about 07:30Z, against snapshot taken_at 2026-12-16T06:16:18Z.

| Item | Decision | Reason | style-check (my runs, saved in style/) |
|---|---|---|---|
| RESUBMIT-V3-core-qrexec-2-PR-259 | post | Clean councils; shape ship on d1bfa463 = bundle tree; Opus code and text with an aws2 transcript; fix and tests split; claims on the proof page | body 0 FAIL 1 WARN; commit-msg 0/0 on both; shape 0 FAIL 3 WARN |
| RESUBMIT-V3-core-qrexec-2-PR-262 | post | Clean councils; body is the round-2 cut text byte for byte (plus permalink); Gemini-written old head fully replaced | body 0 FAIL 1 WARN; commit-msg 0/0; shape 0 FAIL 1 WARN |
| RESUBMIT-V3-core-qrexec-2-PR-263 | post | Same tree ce404c67 as the posted head, shape-reviewed twice; split only; sec grounds first | body 0 FAIL 3 WARN; commit-msg 0/0; shape 0 FAIL 2 WARN |
| RESUBMIT-V3-core-qrexec-PR-256 | hold | "Each commit passes the unit tests ..., including ASan/UBSan" but ASan ran only on the head (ci-summary.txt, proof page). Fix: lane RESUBMIT-V3-core-qrexec runs ASan on each commit and adds it to the proof (body can stay), or rewords in a cut-only round | body 0 FAIL 2 WARN; commit-msg 0/0 on all four; shape 0 FAIL 1 WARN |
| RESUBMIT-V3-desktop-linux-common-PR-83 | hold | [perf:mid] kept by the lane itself while the new run shows no measurable speed-up and a plan critic asked for a priority re-check; no PRIORITY verdict. Fix: orchestrator runs a priority judge; if [perf:low], the lane adds a title_file | body 0 FAIL 3 WARN; commit-msg 0/0; shape 0/0 |
| RESUBMIT-V3-desktop-linux-xfce4-PR-39 | hold | body.md still has the literal `PROOF_URL` (resubmit_apply.py doesn't replace it); the disclosure sentence lacks "what was checked by hand"; a sentence was deleted after the cut round. Fix: lane RESUBMIT-V3-desktop-linux-xfce4 replaces PROOF_URL with the 135db2a4 README permalink and completes the sentence, then runs one cut-only round and requeues | body 0 FAIL 0 WARN; commit-msg 0/0; shape 0 FAIL 1 WARN |

## WARN answers (one sentence each)

- 259 body S6: the warning is on the disclosure, which the rule fixes as one sentence.
- 259 shape test-ratio: each of the three tests guards one behaviour named in the fix commit and fails without its part (arms on the proof page).
- 259 shape test-copy (two): the idle test reuses the start-up sequence that `main` writes 7 times, and the data-process test must send the exec message itself to read the mask before the data vchan connects (DECISION.md).
- 262 body S6: the warning is on the disclosure sentence.
- 262 shape old-tests: the local `from unittest import mock` moved to the module imports because the new tests use it too.
- 263 body W12 (two) and S6: these are the cut critic's sentences; the possessives name the caller and the user plainly, and the semicolon keeps the opt-in precondition as one thought.
- 263 shape test-copy (two): TC_40 writes its expected-answer block inline in every execute() test, so the new tests follow the module.
- 256 body S6 (two): one is the 128 + signal sentence and one is the disclosure; neither is the reason for the hold.
- 256 shape old-tests: the daemon fixtures now capture stderr like `TestClient.start_client()` does (commit a4bc35d6).
- 83 body T1 and W11: both are the cut critic's own sentences; the S6 is on the disclosure.
- 39 shape same-stmt: the `reset_xfcommand_if_default` calls follow the existing step pattern of update-xfce-config.

## Facts checked for every item

- Bundle head and tree equal `head_commit` and `tree_hash`, and each base equals the live base. The author is faycalbaklouti noreply, with no trailers. Tests are in their own commits.
- Live PR heads equal `pr_head_seen`. Only codecov[bot] has commented (none on #39), and there is no review by a person.
- Transcripts on aws2: all V3 lanes ran only on claude-opus-5-5. The #263 code lane (Fable 5.2) has 30 Gemini 4 Neon messages in attempt-1. They only ran checks and copied files and notes, with no edit or commit in the qrexec checkout. lanes4 doesn't resolve, and no item depends on a lanes4 transcript. #39's proof README comes from lane IF9 (Opus by self-report, no transcript on aws2), as its models record says.
- Proof pages at tracker 135db2a4 (on origin/main) carry every body number and the per-step model table matching each item's `models` record.
- Tags agree with the issues: #11378 and #262 are `bug:mid`; #11399, #11331 and #256 are `bug:low`. No PRIORITY-* verdict or SEC-KIND-XFAM confirmation covers these items.
- Duplicates: none in submissions.md or the open-PR lists of qubes-core-qrexec and qubes-desktop-linux-common. The xfce4 open-PR list hit the shared anonymous rate limit and was not retried.

## Notes for the orchestrator

- The #262 line "Fixes QubesOS/qubes-issues#11378" will close an issue whose title also names the file mode, which this version doesn't change. The issue-edit is queued separately (lane TRACKER-NOTES.md 2).
- In #256 the Fixes lines sit above the folds. Moving them below would fit D2.1 item 6 better, but this is not a hold reason.

## Models used for each step of this lane

| Step | Model |
|---|---|
| reading records, transcripts, councils, proofs | Claude Opus 5.5 |
| style-check runs, bundle and tree checks | Claude Opus 5.5 (tools) |
| verdicts and this summary | Claude Opus 5.5 |
