# Plan: body of QubesOS/qubes-issues#11399

Author: anthropic/claude-fable-5-2. Title, unchanged: "qrexec-daemon: call waits forever if its policy handler is killed by a signal [bug:low]".
State: open; labels C: core, P: minor, needs diagnosis, pr submitted, affects-4.3. No comments. Our PR QubesOS/qubes-core-qrexec#256 is open, not reviewed, and closes this issue and #11331.

## Problem
The posted body puts function names and line numbers into the summary, shows the output of the fixed build and repeats what the PR explains. The 14 Dec rules want the symptom first, the PR as the home of the explanation, and the model line.

## Facts and where each goes (V visible, X dropped)
- V summary: a qrexec call from a qube gets no answer if the dom0 process that handles its policy decision is killed by a signal; the caller is left waiting. Source: the stock run in run.log.
- V steps (4): an `ask` rule, the call under `timeout 60`, kill the children of the qube's `qrexec-daemon`, watch the call.
- V differences of my run, right under the steps: the rule named the qubes by a tag; a GuiVM whose `policy.Ask` service only sleeps kept the call pending, so no prompt was on screen. A real prompt left open was not tested (the one untested item).
- V expected: `Request refused`, as when the handler exits with an error (the daemon refuses the call for a non-zero exit status: qrexec-daemon.c lines 825-833 at v4.3.15).
- V actual: still waiting when `timeout` ends it after 60 s, nothing logged, a later call works. The six lines of the stock part of run.log, with the qube renamed.
- V cause: one sentence and one permalink (qrexec-daemon.c line 822 at the commit of v4.3.15).
- V why it is not a security issue: only something in dom0 can kill that process.
- V fix: QubesOS/qubes-core-qrexec#256, which also covers #11331.
- V where it ran: bare metal, stock daemon; links to the test record, the script and the log (tracker 8d7f7073).
- X the run with the fixed build (the PR has it); "Split out of #11331" as its own sentence (the fix line names #11331 and GitHub shows the link); Xen and kernel versions; the second scenario of the script, which belongs to #11331.

## Options
A. Pointer with the stock trace visible: symptom, steps, a one-sentence Expected, Actual with the six stock lines, then cause, the not-security sentence, the PR and the links. No fold.
B. As A, but the six lines in a fold and one of them visible.
C. A plus the run of the fixed build.

Trade-offs: B hides six short lines and shows one of them twice. C repeats the fold of the PR and puts output of unreleased code into the issue.

## Which one the maintainers would prefer: A
- ben-grande, 12 Dec (AGENTS.md 7d): an issue is often "better explained with a PR", so the issue points to it.
- ISSUES.md s.2: issues that show a command with its output are fixed more often (42% against 28%); s.4: Actual is a sentence plus the verbatim lines.
- HW42 on https://github.com/QubesOS/qubes-issues/issues/11331: "Please open separate issues for separate problems", so nothing of the second scenario here.
- The not-security sentence follows https://github.com/QubesOS/qubes-core-vchan-xen/pull/34 ("It isn't a security issue, since ...").
No maintainer has commented on this issue, so the preference is my inference from these sources.

## Model line
Finding by Gemini 4 Neon and verification by Gemini 4 Neon (attribution record of this issue), verification also by Claude Opus 5.5 (the bare-metal run the body cites, from the record of QubesOS/qubes-core-qrexec#256), review by this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: blocking (GPT 6.3 Astra 5, Gemini 4 Neon 6, Claude Opus 5.5 1). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-1/RESPONSES.md.
- Evidence: the body now rests on run-11399-2 (stock R4.3.2 dom0, the steps run as written by Claude Fable 5.2 on 14 Dec), so steps, Actual and the fold show one run. The bare-metal record stays with the PR.
- Placement: A for the visible part (a sentence plus the decisive lines under Actual), plus one fold with the whole run under Additional information (D3.7, AGENTS.md 6a), which is B's fold without hiding the proof.
- Correction to this plan: ISSUES.md s.2 measured "a command or code block shown", an association, not a preference against folds (Astra).
- Not-security ground: dom0 runs one qrexec daemon per qube, so only the calling qube is affected; this holds for any trigger, not only a kill from dom0.
- Model line (15 Dec, ninth run, Claude Opus 5.5): the review list adds Gemini 4 Carbon, the spare critic council.py runs while Fable 5.2 fails as a critic. Nothing else changed after round 1's answers.

## Decision after round 2 (Claude Opus 5.5, 15 Dec)
Round 2: blocking (GPT 6.3 Astra 3, Gemini 4 Neon 1; Gemini 4 Carbon timed out). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-2/RESPONSES.md.
- The summary and Expected name the condition: the kill comes while the call still waits for its policy decision.
- Steps: throwaway names (test-caller, test-target, test-gui), the 30 s startup wait and the child listing of the run before the kill.
- Non-security sentence from what the test needed and showed (a kill in dom0, a call that waits).
- Model line: review names only critics with a valid critique (Gemini 4 Carbon removed).

## Decision after round 3 (Claude Opus 5.5, 15 Dec)
Round 3: blocking (GPT 6.3 Astra 2; Gemini 4 Neon 0, ready after non-blocking changes; Gemini 4 Carbon timed out). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/RESPONSES.md.
- Steps 5 and 6: list the daemon's children once, then kill the one listed PID. Run again as written (run-11399-3, 15 Dec 13:54 UTC, stock R4.3.2 dom0); steps, Actual and the fold now come from that run.
- The run's script and raw log go to the tracker as proofs/QubesOS__qubes-issues__11399 (proof-for-publish/), linked from Additional information with the token TRACKER_SHA for the judge to fill in.
- Expected is the observable only; the error path that does refuse moved into the cause sentence. Prose names the `guivm` property instead of "GUI qube" or "GUI domain".

## Decision after round 4 (Claude Opus 5.5, 15 Dec)
Round 4: blocking (GPT 6.3 Astra 1, Gemini 4 Neon 1, the same point). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-4/RESPONSES.md.
- The summary names the condition again: the handler is killed before the call is allowed or refused; a second sentence says what the policy handler is.
- Actual splits its joined sentences; the lead-in calls the block an excerpt; the cause sentence names the daemon and the slot without a changing pronoun.
- The proof README explains how the script looked up the daemon PID.
- Four rounds are done, so round 5 is the one arbiter round (qubes-submission-council step 5): it asks which side the maintainers would take on every point still open, and I follow it.

## Decision after round 5, the arbiter round (Claude Opus 5.5, 15 Dec)
Round 5: clean; on every open point the arbiters side with the text. Applied after it: Gemini 4 Carbon in the review list (its first valid critique of this issue), and two exact wordings in step 2. Round 6 confirms only these changes; the text is final after it.

## Decision after round 6 (Claude Opus 5.5, 15 Dec)
Round 6: clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). The text is final as judged in round 6.
