# Council RESUBMIT-V3-core-qrexec-2-PR-259-body, round 1 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 50 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-259-body/round-1/cut-body-r1.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qrexec-agent wakes up once a second in every running qube, even when nothing happens." WITH "qrexec-agent wakes up every second in every running qube, even when idle."
- REPLACE "The cause is the main loop, which passes a fixed 1 s timeout to ppoll()." WITH "The main loop passes a fixed 1 s timeout to ppoll()."
- REPLACE "The only timed work in that loop is dropping trigger requests that stay incomplete for 5 s." WITH "Only trigger requests that remain incomplete for 5 s need a timer."
- REPLACE "With this change, the 1 s timeout applies only while a trigger request is incomplete. The rest of the time, ppoll() waits for an event." WITH "The 1 s timeout now applies only while a trigger request is incomplete. Otherwise, ppoll() waits for an event."
- REPLACE "An incomplete request is still dropped within a second after its 5 s, as before." WITH "An incomplete request is still dropped within a second of the 5 s deadline."
- REPLACE "To prevent that, SIGTERM is now blocked outside ppoll(), as SIGCHLD already is, and a pending SIGTERM ends the loop." WITH "The loop now blocks SIGTERM outside ppoll(), as it already does for SIGCHLD, and exits on a pending SIGTERM."
- REPLACE "The data handling process unblocks SIGTERM again, so the programs it starts, such as the logger for a service's stderr, don't inherit it blocked." WITH "The data handling process unblocks SIGTERM for programs it starts, including the logger for a service's stderr."
- REPLACE "Services were never affected, because they clear their mask before they run." WITH "Services were unaffected: they clear their mask before running."
- DELETE "Please check the SIGTERM handling around ppoll() in the main loop."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2. The change was built on 4.3.15 and installed in a clone of fedora-44-xfce, next to a qube with the official 4.3.15 agent." WITH "On bare-metal Qubes OS 4.3.2, I compared a patched 4.3.15 build in a fedora-44-xfce clone with the official 4.3.15 agent in another qube."
- REPLACE "While idle, the agent's main thread had 59 to 60 context switches per minute with the official agent and 0 with the change, and the count went back to 60 after I put the official packages back." WITH "The idle main thread had 59 to 60 context switches per minute with the official agent, 0 with the patch and 60 after I restored the official packages."
- REPLACE "An incomplete trigger request is still dropped after 5 s with both agents, and with the change the wakeups stop after that." WITH "Both agents dropped an incomplete trigger request after 5 s; only the patched agent stopped waking up afterward."
- REPLACE "Calls, denied calls, qvm-run, agent restarts and shutdown behaved the same with both agents, and the unit tests pass on each commit and under ASan and UBSan." WITH "Allowed and denied calls, qvm-run, agent restarts and shutdown behaved alike with both agents; unit tests pass on each commit and under ASan and UBSan."

### Reader

1. This removes the once-per-second wakeup of an idle `qrexec-agent`. It keeps the timer for incomplete trigger requests and makes sure the agent can still shut down promptly when it waits indefinitely.

2. Every running qube incurs an unnecessary wakeup every second, even when the agent has no work to do.

3. The agent uses a one-second timeout only while a trigger request is incomplete. It also changes how it handles SIGTERM around `ppoll()` and restores signal delivery for programs started by the data handling process.

4. Only incomplete requests need periodic checks. Waiting indefinitely otherwise avoids idle wakeups, but requires handling SIGTERM without relying on the next timeout. The existing SIGCHLD handling provides a precedent.

5. I'd check that SIGTERM still stops the agent when idle and when a descriptor stays ready, that incomplete requests still expire on time, and that child processes inherit the intended signal mask.

6. “Services were unaffected: they clear their mask before running.”

   “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.”

7. Yes. I'd want to see the before-and-after wakeup measurements and whether the tests cover the SIGTERM race and trigger timeout behavior.
