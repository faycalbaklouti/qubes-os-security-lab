# Council RESUBMIT-V3-core-qrexec-2-PR-259-body, round 2 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-259-body/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The main loop passes a fixed 1 s timeout to ppoll(). Only trigger requests that remain incomplete for 5 s need a timer." WITH "The main loop gives ppoll() a fixed 1 s timeout, but only incomplete trigger requests need a timer."
- REPLACE "An incomplete request is still dropped within a second of the 5 s deadline." WITH "The agent drops incomplete requests within 1 s after the 5 s deadline."
- REPLACE "The loop now blocks SIGTERM outside ppoll(), as it already does for SIGCHLD, and exits on a pending SIGTERM. The check is needed because ppoll() leaves SIGTERM pending when a descriptor is ready." WITH "The loop now blocks SIGTERM outside ppoll() and exits on a pending SIGTERM. A ready descriptor leaves the signal pending."
- REPLACE "Services were unaffected: they clear their mask before running." WITH "Services clear their own mask before running."
- REPLACE "On bare-metal Qubes OS 4.3.2, I compared a patched 4.3.15 build in a fedora-44-xfce clone with the official 4.3.15 agent in another qube." WITH "On bare-metal Qubes OS 4.3.2, I compared patched and official 4.3.15 agents in a fedora-44-xfce clone and another qube, respectively."
- REPLACE "full results are at PROOF_URL." WITH "see PROOF_URL for details."

### Reader

1. This removes the once-per-second wakeup from idle qrexec agents. It also changes how the agent handles SIGTERM so it can still shut down promptly when it waits indefinitely for events.

2. Every running qube incurs a wakeup every second, even when the agent has nothing to do. The text doesn't quantify the cost to users.

3. The agent uses the one-second timeout only while a trigger request is incomplete. Otherwise, it waits indefinitely for an event. It also changes the SIGTERM mask in the main loop and in processes that start other programs.

4. Only incomplete requests need periodic deadline checks. Removing the timeout also removes the next guaranteed wakeup, so the agent needs to handle SIGTERM without relying on one.

5. I'd check that SIGTERM still causes prompt exit when a descriptor is continuously ready, that incomplete requests still expire on time under load, and that services and their loggers inherit the intended signal mask.

6. I'd have skimmed these sentences:
   - “A ready descriptor leaves the signal pending.”
   - “Services clear their own mask before running.”
   - “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.”

7. Yes. I'd want to see how the tests established that idle wakeups stopped and how they exercised the SIGTERM race. The latter is the part I'd be most concerned about before merging.
