# Responses to round 1, RESUBMIT-ISSUES-qi-7-11399

Author of these responses and of the round 2 text: Claude Opus 5.5 (the lane's writer since 15 Dec 10:09 UTC, while Fable 5.2 access is constrained; user rule of 15 Dec). The round 1 text was Claude Fable 5.2's.

The main change: the body now rests on run-11399-2 (written and started by Claude Fable 5.2 on 14 Dec 21:53 UTC, stock R4.3.2 dom0, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, rpm -V clean), which ran the steps as the body now gives them. The steps are those commands with the qubes renamed, so the output under Actual and in the fold is the output of the steps. The bare-metal record of the fix PR is no longer cited; the PR carries it.

## GPT 6.3 Astra

Blocking
1. Summary omits when the handler must die; OOM untested. Fixed: the summary says what ran ("if a signal kills the process ... forked for the call's policy decision"), and the OOM example is gone. The kill happens while the call waits, which steps 4 and 5 show.
2. "My run differed in two points" understates the differences. Fixed: the steps are now the commands of run-11399-2 (fresh throwaway qubes, the actual service name, the sleeping `policy.Ask`, `</dev/null`, the five-second delay, the newest child only). The one remaining difference from a desktop is named under the steps: step 2 stands in for an unanswered prompt.
3. "should handle the killed child the same way" is an unmarked inference. Fixed: deleted. The body says only "I didn't test with a real prompt."
4. No fold for the observed trace. Accepted (D3.7, AGENTS.md 6a): the whole run is in one fold under Additional information, and the seven decisive lines stay visible under Actual.
5. "only something in dom0 can kill that process" is not shown for every trigger. Fixed with a ground that holds for any trigger: dom0 runs one qrexec daemon per qube, so only the qube that made the call is affected (the daemon's command line in the fold names the one qube it serves). I didn't use "The test showed no security impact": a test doesn't show the absence of impact.

Non-blocking
1. Release name. Fixed: "Qubes OS 4.3.2" plus the package.
2. GuiVM term. Fixed: "GUI qube" in the step; the property `guivm` is in the command.
3. Expected needs the pending condition; extend the link to 822-842. The Expected now says "right after the kill" for this case. Link extended to L822-L843 (skip, refusal path, slot release, at v4.3.15; checked with `git show v4.3.15:daemon/qrexec-daemon.c`).
4. "logs nothing" is broader than the check. Fixed: "logs nothing about the killed process" (Actual) and "about it" (summary); the fold shows the 30 added lines, all from the notification proxy.
5. Rename note after the block; "second child" not shown. Fixed: "From my run, with the qubes renamed:" comes before the block; the sentence about the second child is gone (the new run had one child).
6. PLAN misstates the study feature. Accepted: noted at the end of PLAN.md.
7. Keep the release permalink and links. Kept the permalink; the old test record, script and log belong to the PR's record now that the body cites its own run in the fold.
8. Limitation budget applies to visible prose. Agreed; one untested item visible.
9. Model line. Kept the steps from the record; verification now also names Claude Fable 5.2 (run-11399-2) and Claude Opus 5.5 (the bare-metal run of the PR's record, part of this issue's verification history); text names Claude Fable 5.2 and Claude Opus 5.5.
10. Headings and title per brief. Agreed.
CHOICE B: taken in substance (fold plus visible decisive lines); see PLAN.md.

## Gemini 4 Neon

Blocking
1. Summary names the wrong process; eight-word subject. Fixed: "the process that the qrexec daemon in dom0 forked for the call's policy decision"; the subject of the if-clause is now "a signal".
2. "The second child" claim. Fixed: removed; the new run had one child, the one step 5 killed.
3. Steps vs script output; rename note placement. Fixed: the steps are the script's commands, the output is theirs, the note comes before the block, and the step numbers in the output match the body's steps.
4. `.policy` suffix and order. Fixed: step 3 names `/etc/qubes/policy.d/25-test.policy` (the run used `25-*.policy`, which sorts before `90-default.policy`).
5. Inference without a reason; `should`. Fixed: the inference is gone (see Astra 3).
6. Model line omits the title's author. Fixed: text by Claude Fable 5.2 and Claude Opus 5.5; Claude Opus 5.5 also wrote the original title and body (attribution record), so no extra clause is needed here. CONTEXT-ALL.md rule 8 now covers titles written by another model.

Non-blocking
1. "its slot", range. Fixed: "the call's `policy_pending` slot", range L822-L843.
2. "left waiting" passive. Fixed: "The caller keeps waiting".
3. Run-differences paragraph wording. Replaced by one sentence about step 2.
4. Step punctuation. Fixed: every step ends with its command or a period consistently.
5. Narrow non-security rationale. Fixed as Astra 5, which covers crashes too.
6. "on bare metal", shared links. Accepted: neither appears now.
7. Rule 3. Accepted: CONTEXT-ALL.md rule 3 now asks for the steps that ran.
8. Rule 5 and #11405. Accepted: rule 5 names #11403 and #11405.
9. Rules 7 and 10. Accepted: rule 7 keeps further caveats in the fold or record; rule 10 allows Xen, kernel or stubdomain versions where the bug lives there.
CHOICE A: the visible lines follow A; the fold follows the issue rules (D3.7).

## Claude Opus 5.5

Blocking
1. "The second child belonged to an earlier call." Fixed: removed (see Neon 2).

Non-blocking
1. Rename note before the block. Fixed.
2. "This isn't a security issue"; third name for the handler. Fixed: "The bug isn't a security issue"; the forked process is named once in the summary and referred back to.
3. "its slot". Fixed.
4. OOM example. Removed (Astra 1); a signal is what ran.
5. "left waiting". Fixed.
6. Step 2 vs run (qvm-run, </dev/null). Fixed anyway: the steps now use the commands that ran.
7. Context rules sound. Rule 2's placement is now followed.
8. No comments on the issue. Agreed.
9. "forever" in the title. Out of scope for this lane (title changes only with the kind tag); reported in SUMMARY.md for the orchestrator.
