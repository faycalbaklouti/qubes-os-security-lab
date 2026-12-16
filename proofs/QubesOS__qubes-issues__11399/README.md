# qubes-issues#11399: a qrexec call waits when its policy handler is killed

Issue: https://github.com/QubesOS/qubes-issues/issues/11399. Fix: https://github.com/QubesOS/qubes-core-qrexec/pull/256.

A qrexec call from a qube gets no answer if a signal kills its policy handler before the call is allowed or refused. The policy handler is the process that the qube's qrexec-daemon in dom0 forks to get the policy decision. This run shows it on the stock daemon, with the steps of the issue run as written.

## What was run

Script: `run-11399-3.sh`. Output: `run-11399-3.raw.log`, unedited. Both are the files that ran. The log keeps the original names of the three throwaway qubes, created in the order caller, target, third qube. The issue renames them after these roles.

1. Create the three app qubes and start the caller.
2. Give the third qube a `policy.Ask` service that only sleeps, and make that qube the caller's `guivm`. Calls from the caller that match an ask rule then wait without a prompt.
3. Add an `ask` rule for `test.Ask` from the caller to the target.
4. Wait 30 seconds and start a `test.Ask` call from the caller to the target, with a 60-second `timeout`.
5. Five seconds later, list the children of the caller's qrexec-daemon once. The script looked up the PID of the daemon once, just before the call of step 4, and the log shows that PID in its step 4 line. Under step 5 the log prints the lookup as the issue gives it, without running it again. Run at step 5, it finds the same process, because `pgrep -o` takes the oldest match and the handler is a younger fork with the same command line.
6. The list had one line, so kill exactly that PID with `kill -9`.
7. After the call returns, call `qubes.GetDate` from the same qube.

## Result

| Check | Stock 4.3.15 daemon |
|---|---|
| Children of the caller's qrexec-daemon right before the call | 0 |
| Five seconds after the call started | 1 child (PID 500688), 2 seconds old |
| One second after `kill -9 500688` | the process is gone, and the daemon has 0 children |
| The `test.Ask` call | no answer; its 60-second `timeout` ended it (exit 124, 63 s after the start) |
| `qubes.GetDate` from the same qube afterwards | works (exit 0) |
| Caller's qrexec log after the start of the call | 30 lines, all from the notification proxy (no notification daemon on this dom0); none about the killed process |

The policy daemon logged no decision for the `test.Ask` call. It allowed ten `qubes.Notifications` calls and the `qubes.GetDate` call of the same qube in that time.

## The same code on main

The issue links the code of the 4.3.15 release (tag `v4.3.15`, commit 205db68). The code that handles the exit of a policy handler is unchanged on main. Script: `main-comparison.sh`, run in a clone of qubes-core-qrexec. Output: `main-comparison.log`, unedited.

On 16 Dec 2026, main was at af10573. Between `v4.3.15` and main, `daemon/qrexec-daemon.c` changed in six places, all at line 1183 or later. Lines 815 to 845 are identical, including the `if (!WIFEXITED(status)) continue;` that skips a handler killed by a signal without refusing its call.

## Environment

The dom0 ran Qubes OS 4.3.2 with the stock `qubes-core-qrexec-dom0-4.3.15-1.fc41` (`rpm -V` clean before and after), in a KVM virtual machine. Nothing here depends on timing or memory. Date: 15 Dec 2026. The script removed the three qubes and the policy file at the end.

Not covered: a real confirmation prompt (step 2 stands in for a prompt that nobody answers). The fixed daemon and its test are in the record of the PR, [proofs/QubesOS__qubes-core-qrexec__256](../QubesOS__qubes-core-qrexec__256/README.md).

Models used: verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11399 -->
## Models used for each step of QubesOS/qubes-issues#11399

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon |
| verification | Gemini 4 Neon (hostile verifiers, 2 Dec); Claude Opus 5.5 (bare-metal run in the QubesOS/qubes-core-qrexec#256 record; the 15 Dec run of these exact steps, proof README) |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by GPT 6.3 Astra, round 2 cut-only edits and reader by GPT 6.3 Astra |
| text | Claude Fable 5.1 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council); fact sheet, plan, small author fixes and restorations by Claude Opus 5.5 (this lane); proof page section 'The same code on main' by Claude Opus 5.5 (this lane, 16 Dec hold answer) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11399 -->
