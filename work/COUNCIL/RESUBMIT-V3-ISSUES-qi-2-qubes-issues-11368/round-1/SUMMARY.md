# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 30 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368/round-1/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube that had `dom0:mic` attached controls how fast it reads its side of the audio vchan. By reading slowly, it can keep receiving dom0's microphone audio after the user detaches the microphone." WITH "A compromised qube that had `dom0:mic` attached can keep receiving dom0's microphone audio after the user detaches it by reading slowly from its audio vchan."
- REPLACE "`qvm-device` and the tray both show the microphone as detached." WITH "`qvm-device` and the tray show the microphone as detached."
- REPLACE "No audio recorded after the detach reaches the qube, and `/audio-input/mic-test` becomes `0` right after the detach." WITH "No audio recorded after the detach reaches the qube, and `/audio-input/mic-test` immediately becomes `0`."
- REPLACE "A qube that read nothing and was then attached again received all 3.0 s of audio recorded while it was detached." WITH "On reattachment, a qube that read nothing received all 3.0 s of audio recorded while detached."
- REPLACE "`pacat-simple-vchan` is the only place that stops the recording." WITH "Only `pacat-simple-vchan` stops recording."
- REPLACE "The full logs, the other cases and the runs with the PR are on the" WITH "Full logs, other cases and runs with the PR are on the"

### Reader

1. A compromised qube can keep listening to the microphone after the user detaches it, even though the tray and `qvm-device` show it as detached. A blocking audio write prevents the daemon from processing the request to stop recording.

2. Users who previously granted microphone access to a compromised qube with dom0 as its audio qube can have private conversations recorded after revoking access. The test captured all five seconds of sound played after detachment.

3. Not stated. The issue points to QubesOS/qubes-gui-daemon#198 for the fix.

4. Not stated. The issue explains the cause but leaves the choice of fix to the linked PR.

5. I'd check that detaching stops recording promptly whether the qube reads slowly or stops reading entirely, that reattaching doesn't deliver audio recorded while detached, and that normal recording still works.

6. I would have skimmed these sentences:
   - “It serves the two audio vchans, asks to record and reads 3724 bytes every 100 ms.”
   - “The same code is on `main` at `4d8c2519ec`.”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section here. I'd open the slow-reader trace to see how the test distinguishes audio recorded after detachment from audio already buffered before it.
