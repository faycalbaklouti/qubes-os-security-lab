# Council RESUBMIT-V3-gui-daemon-PR-198-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 40 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-PR-198-body/round-1/cut-body-r1.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube that has the microphone attached can keep getting recorded audio after the user detaches the microphone in dom0. It controls how fast it reads its record vchan, and reading slowly, or not at all, is enough." WITH "A compromised qube with the microphone attached can keep receiving audio recorded after the user detaches it in dom0 by reading its record vchan slowly or not at all."
- REPLACE "I showed this on Qubes OS 4.3.2 with dom0 packages built from `main`. A qube that read 37 kB/s got the 5 s of audio played after the detach, and the detach took effect only after 64 s." WITH "On Qubes OS 4.3.2 with dom0 packages built from `main`, a qube reading 37 kB/s got all 5 s of audio played after detach. Detach took 64 s."
- REPLACE "A qube that read nothing while the microphone was detached and attached again got the 3 s recorded in between." WITH "A qube that stopped reading across detach and reattach got the 3 s recorded in between."
- REPLACE "With this change it got none in both cases, and the detach took effect within 30 ms." WITH "With this change the qube got no audio in either case, and detach took effect within 30 ms."
- REPLACE "Because of that, it doesn't see the QubesDB change from the detach, and the recording stream stays connected." WITH "It misses the QubesDB change on detach, so the recording stream stays connected."
- REPLACE "This change opens the record vchan in non-blocking mode, and `send_rec_data()` writes only what fits. The rest waits in the recording stream's queue, and `vchan_rec_callback()` sends it when the qube reads. This way pacat-simple-vchan stays in its main loop and handles the detach." WITH "The record vchan is now non-blocking. `send_rec_data()` writes what fits, and `vchan_rec_callback()` sends the queued audio when the qube reads. The main loop can then handle detach."
- REPLACE "Checking QubesDB before each blocking write would also stop the audio, but pacat-simple-vchan would still be blocked while the qube doesn't read." WITH "Checking QubesDB before each blocking write would stop the audio but still block the main loop while the qube doesn't read."
- REPLACE "The playback vchan is non-blocking now too, so a playback read can't stall the main loop either." WITH "The playback vchan is also non-blocking so reads can't stall the main loop."
- REPLACE "pacat-simple-vchan reads it only when data is ready, so nothing changes for a qube that keeps to the protocol." WITH "Reads already wait for data readiness, so behaviour is unchanged for qubes following the protocol."
- REPLACE "I based this part on reading libxenvchan. No run showed a blocked playback read on `main`." WITH "This follows from libxenvchan's code; no test showed a blocked playback read on `main`."
- DELETE "One behaviour changes."
- REPLACE "After a long stall, the qube first gets the audio queued in the meantime, up to the stream's `maxlength` (4 MiB with PipeWire, about 24 s of audio)." WITH "After a long stall, the qube first gets queued audio up to the stream's `maxlength` (4 MiB with PipeWire, about 24 s)."
- REPLACE "I left it as it is, because `-b` still selects waiting for the qube over discarding. Please say if you want other wording." WITH "`-b` still waits for the qube rather than discarding audio. Should the wording change?"
- REPLACE "I installed dom0 packages built from `main`, from this tree and from `main` again, in turn." WITH "I installed dom0 packages from `main`, this tree and `main` again, in that order."
- REPLACE "A test program in a test qube took the place of the audio agent and read the recorded audio slowly or not at all, while dom0 played marker bytes before and after `qvm-device mic detach`." WITH "A test program replaced the qube's audio agent and read slowly or not at all while dom0 played marker bytes before and after `qvm-device mic detach`."
- REPLACE "`x5a` is the bytes of audio played after the detach that the qube received." WITH "`x5a` counts bytes the qube received from audio played after detach."

### Reader

1. A compromised qube can delay microphone revocation by slowing down or stopping its reads from the audio channel. The patch keeps the audio daemon responsive to detach requests while preserving queued recordings when the microphone remains attached.

2. Users who detach a microphone from a compromised qube can still be recorded after requesting detach in dom0. The qube can even recover audio recorded between detach and reattach. This affects Qubes OS 4.3 and 4.3.2.

3. Both audio channels become non-blocking. The recording path writes what fits and sends queued audio as the qube resumes reading, leaving the main loop free to process microphone revocation.

4. Blocking writes prevent the daemon from processing QubesDB notifications. Checking permission before each write would still leave the main loop stuck. Queuing preserves the reason blocking became the default: avoiding audio loss when the reader temporarily falls behind.

5. I'd check that detach clears pending recordings before reattach, that the larger backlog doesn't cause unacceptable latency during normal use, and that playback needs to change in the same patch. I'd also update the `-b` help text to describe the buffering behavior rather than promise blocking I/O.

6. I would have skimmed these sentences:

   > Qubes OS 4.3 is affected as well.

   > This follows from libxenvchan's code; no test showed a blocked playback read on `main`.

   > After 35 s without reads, the qube got 4,777,984 bytes, against 608,256 on `main`.

   > Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.

7. Yes. I'd want to see how the tests distinguish audio captured after revocation from audio already buffered before it, how detach latency was measured, and whether ordinary recording and playback still work.
