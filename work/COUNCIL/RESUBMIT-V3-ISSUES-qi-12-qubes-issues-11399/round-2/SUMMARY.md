# Council RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qrexec call from a qube gets no answer if a signal kills its policy handler before the call is allowed or refused. The caller waits until something else ends it." WITH "If a signal kills the policy handler before it allows or refuses a qrexec call, the caller waits until something else ends it."
- REPLACE "This happens when the OOM killer or a `kill -9` in dom0 hits the handler while the decision is pending, for example while an ask prompt is open." WITH "For example, the OOM killer or `kill -9` in dom0 can kill the handler while an ask prompt is open."
- DELETE "Later calls from the same qube still work."
- REPLACE "Give the third qube a `policy.Ask` service that only sleeps, and make it the caller's `guivm`, so calls that match an `ask` rule wait without a prompt:" WITH "Make the third qube the caller's `guivm` and have `policy.Ask` sleep instead of showing a prompt:"
- REPLACE "The call from step 4 fails with `Request refused` right after the kill." WITH "The call fails with `Request refused` immediately after the kill."
- REPLACE "The call gets no answer and returns only when its 60-second `timeout` ends it, 63 s after it started, with `exit=124`." WITH "The call gets no answer. The 60-second `timeout` ends it after 63 s with `exit=124`."
- REPLACE "The caller's qrexec log has no line about the killed process, and a `qubes.GetDate` call from the same qube afterwards works." WITH "The caller's qrexec log omits the killed process. A later `qubes.GetDate` call from the same qube works."
- REPLACE "I think the cause is that the daemon refuses a pending call when its policy handler exits with an error, but skips a handler that a signal killed, so it neither refuses the call nor frees its slot." WITH "The daemon appears to refuse pending calls when the handler exits with an error but skip handlers killed by signals, leaving the call unanswered and its slot occupied."
- REPLACE "Step 2 stands in for a confirmation prompt that nobody answers. I didn't test a real prompt." WITH "Step 2 simulates an unanswered confirmation prompt. I didn't test a real one."
- REPLACE "The script and raw log of these steps:" WITH "Script and raw log:"

### Reader

1. A qrexec call can hang if a signal kills its policy handler before it makes a decision. The report reproduces this on Qubes R4.3 with a simulated confirmation prompt and points to a fix in qubes-core-qrexec#256.

2. The calling qube gets no answer and waits until an external timeout or another interruption ends the call. Other calls from the same qube still work. The report suggests the unanswered call also keeps its slot occupied.

3. The intended change is to refuse the pending call immediately when a signal kills its handler. The implementation is not stated.

4. The daemon already refuses calls when handlers exit with an error. A handler killed by a signal likewise cannot return a policy decision.

5. I'd check that the fix releases the occupied slot, sends exactly one refusal, and leaves calls that already received a decision alone. I'd also want to see the result with a real confirmation prompt and understand how #11331 relates to the fix.

6. I skimmed these lines:
   - “Code: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L822-L843 (4.3.15; the same on main).”
   - “Step 2 simulates an unanswered confirmation prompt.”
   - “Script and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a47541b93e5144e60b5d47cbf6f6fe56b1463b0a/proofs/QubesOS__qubes-issues__11399/README.md”
   - “Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the run” to check that the handler died while the decision was pending and that the caller timed out afterward.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "if its policy handler is killed by a signal" WITH "if a signal kills its policy handler"

### Reader

1. A qrexec call can go unanswered if a signal kills the process handling its policy decision. The title classifies this as a low-priority bug.

2. The caller gets no answer. Whether the call hangs indefinitely or eventually times out is not stated.

3. Not stated.

4. Not stated.

5. Which signals trigger this? What should the caller receive when the handler dies? Does the fix preserve normal allow and deny decisions?

6. None.

7. No. The supplied text contains only the issue title. There is no “Testing and verification” section to open.
