# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11368/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The qube controls how fast it reads the recorded audio, and reading slowly is enough." WITH "The qube controls its read rate. Reading slowly is enough."
- REPLACE "Reproduced on bare-metal Qubes OS 4.3.2: a qube reading 37 kB/s still received all 5 s of audio played after the detach." WITH "On bare-metal Qubes OS 4.3.2, a qube reading at 37 kB/s received all 5 s of audio played after the detach."
- REPLACE "The test program counts the bytes of each sound that reach the qube." WITH "The program counts bytes received per sound."
- REPLACE "so while the qube reads slowly it doesn't handle that QubesDB change, and the recording stream stays connected." WITH "so a slow reader delays handling the QubesDB change and keeps the recording stream connected."
- REPLACE "QubesOS/qubes-gui-daemon#198 stops these writes from blocking, so the detach disconnects the recording stream right away." WITH "QubesOS/qubes-gui-daemon#198 makes these writes nonblocking so detach disconnects the stream immediately."

### Reader

1. **What is this about?** A compromised qube can keep listening after the user revokes microphone access. A slow reader can block the audio daemon from processing the detach request even though the tray and `qvm-device` show the microphone as detached.

2. **What goes wrong today, and for whom?** Users who grant microphone access to a compromised qube with dom0 as its audio qube can have private conversations recorded after detaching the microphone. The test captured all five seconds of sound played after detachment.

3. **What does the change do?** QubesOS/qubes-gui-daemon#198 makes audio writes nonblocking so the daemon can process the detach request immediately.

4. **Why this approach?** The blocking write prevents the daemon from acting on the QubesDB change that revokes microphone access. Nonblocking writes let it process that change independently of how quickly the guest reads.

5. **What would you check or ask before merging?** I'd check that the fix prevents both continued recording and delivery of audio recorded while detached upon reattachment. I'd also check whether normal recording still works without audible dropouts.

6. **Which sentences would I have skipped?**
   - “The qube controls its read rate.”
   - “Reading slowly is enough.”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. **Would I open “Testing and verification”?** There's no section with that title. I'd open the proof page because the visible text establishes the bug but doesn't give the results with the fix applied.
