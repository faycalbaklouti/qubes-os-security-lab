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
