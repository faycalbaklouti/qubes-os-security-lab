# Facts for the text of QubesOS/qubes-gui-daemon#198 (revision of 16 Dec 2026)

For the prose writer. Written by Claude Opus 5.5 from the final diff (tree `8d6de2cc280870e02e35d5451f28c1c491e15bbf`, one commit on `main` `4d8c2519ec70`), the proof page and its logs. Nothing here comes from the body that is on the PR now.

Place codes: V visible text, T the bold "Testing and verification" fold, F a plain trace fold below it, P proof page only, X leave out. Every number is in the log named with it.

The proof page is one link, written `PROOF_URL` in the text; the publisher replaces it with the tracker permalink of `proofs/QubesOS__qubes-gui-daemon__198-revision/README.md`.

## Title

`pulse: wait for record vchan space in the main loop [sec:mid]` (the commit subject plus the tag set by the priority re-judge of 15 Dec).

## Security grounds (V, first paragraph, one short paragraph)

- Attacker: a compromised qube that has the microphone attached. It controls how fast it reads the recorded audio from its vchan.
- Boundary: the user's decision in dom0 to take the microphone away from that qube (`qvm-device mic detach`, or the devices widget). The qube still gets audio recorded after that decision.
- Precondition: the user attached the microphone to that qube before. Attaching is a per-qube choice; no qube has the microphone by default.
- Shown: on Qubes OS 4.3.2 with dom0 packages built from `main`, a qube that read 37 kB/s got the 5 s of audio played after the detach, and the detach took effect only after 64 s. A qube that read nothing while the microphone was detached and attached again got the 3 s recorded in between. With this change it got none in both cases, and the detach took effect within 30 ms.

## What breaks, cause, change (V)

1. [S] A qube with the microphone attached can keep receiving audio recorded after the user detaches the microphone, if it stops reading the recorded audio or reads it slowly. Qubes OS 4.3 and `main` are affected; the first proof of this PR showed the late detach with the official 4.3.20 packages.
2. [C] With the default `-b`, pacat-simple-vchan waits inside `libvchan_write()` while the qube doesn't read. It doesn't see the QubesDB change from the detach, so the recording stream stays connected.
3. [W] The change: the record vchan is opened non-blocking and `send_rec_data()` writes only what fits. The rest waits in the recording stream's queue, and `vchan_rec_callback()` sends it when the qube reads, so pacat-simple-vchan stays in its main loop and handles the detach.
4. [W] The playback vchan is opened non-blocking too, so a playback read can't stall the main loop either. pacat-simple-vchan reads it only when data is ready, so nothing changes for a qube that keeps to the protocol. This part comes from reading libxenvchan; no run showed a blocked playback read on `main`.
5. [W, one clause] `-b` keeps its meaning for the data: nothing is discarded while the stream's queue has room. 9795a4e made blocking the default so that nothing is dropped (QubesOS/qubes-issues#8887).
6. [W, one clause, only if it fits] The smaller alternative, checking QubesDB before each blocking write, stops the audio but leaves pacat-simple-vchan blocked while the qube doesn't read.
7. [L, required: behaviour change beyond the bug] After a long stall, the qube first gets the audio queued meanwhile, up to the stream's `maxlength` (4 MiB with PipeWire, about 24 s of audio). Logs: 4,777,984 bytes after 35 s without reads, against 608,256 on `main`.
8. [Q, optional, one clause] The `-b` help line still says "always block on vchan I/O". I left it, because `-b` still selects waiting for the qube over discarding; maintainers may want other wording.

## Testing and verification (T, three to five plain sentences)

- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off), PipeWire 1.2.8 in dom0. dom0 RPMs built from `main`, from this tree and from `main` again were installed in turn; at the end the official 4.3.20 packages went back and `rpm -V` was clean.
- How: a test program in a throwaway qube took the place of the audio agent and read the recorded audio slowly or not at all; dom0 played marker bytes before and after `qvm-device mic detach`.
- Before and after: on `main` the qube got all audio played after the detach, and the detach took effect after 64 s or only when the qube read again; with this change it got none, within 30 ms (table below, from `logs/run-main-revision-main.log`).
- Regression: the qube's own PipeWire agent (record, play, detach, attach, a 30 s stop), the older agent's ring sizes, `-n`, a PipeWire restart in dom0 and the repository's microphone tests (9 of 9) behaved the same on both builds. Build with `-Werror`, black and the microphone tests were run again on this tree on 16 Dec.
- Not tested: the older PulseAudio agent itself (only its ring sizes), an AudioVM other than dom0, `qubes.tests.integ.audio`.
- Proof link: PROOF_URL.

| Case (from the log) | `main` | this change | `main` again |
|---|---|---|---|
| Slow reader, 5 s played after the detach: bytes the qube got | 881,852 | 0 | 881,850 |
| Same case: detach took effect after | 64,178 ms | 24 ms | 64,043 ms |
| No reads, detach, 3 s, attach again: bytes the qube got | 529,052 | 0 | 529,052 |

## Decisive lines (F, one plain fold, verbatim from `logs/run-main-revision-main.log`)

`rcmain` is `main`, `rc198` this tree (built as commit 7395373, same tree), `x5a` the bytes of audio played after the detach that the qube received, `mic 70 6 3724` a reader of 3724 bytes per 100 ms for 70 s.

```
-- rcmain-slow37k-long: guest 'mic 70 6 3724'
     RESULT total=2772992 x11=529080 x5a=881852 frames=693248 jumps=86
   /audio-input/mic-test after the detach: detach+64178 ms (values seen: 1 0 )
-- rc198-slow37k-long: guest 'mic 70 6 3724'
     RESULT total=203324 x11=97896 x5a=0 frames=50831 jumps=15
   /audio-input/mic-test after the detach: detach+24 ms (values seen: 1 0 )
-- rcmain-again-slow37k-long: guest 'mic 70 6 3724'
     RESULT total=3078144 x11=529080 x5a=881850 frames=769536 jumps=89
   /audio-input/mic-test after the detach: detach+64043 ms (values seen: 1 0 )
```

## References (V, last lines)

- `Fixes QubesOS/qubes-issues#11368`.
- The disclosure sentence is added after the text by the lane, not by the writer.

## Leave out (X or P)

- Demi Marie Obenour's comment on the PR (14 Dec): asks for nothing (X).
- Backport: the commit cherry-picks cleanly onto `release4.3` (P).
- A qube that floods vchan events, the connect/disconnect race, holes in the record stream: present on `main`, tracker notes (P).
- pacat memory after a 35 s stall (RSS 6.6 MB growing to 12.9 MB, flat from 25 s on; CPU 0.63 s) (P).
- The PR's earlier commit and its history (X).

## Who did what (for the disclosure sentence and the proof page, not for the writer)

- Finding: an earlier AI audit session; the attribution record has no entry, so its model is not recorded.
- Patch: Claude Opus 5.5 (record path) and Claude Fable 5.2 (playback flag, comments, commit message), lane RESUBMIT-CODE-gui-daemon, 14 Dec.
- Lab runs: Claude Opus 5.5 and Claude Fable 5.2, lane RESUBMIT-CODE-gui-daemon, 14 Dec, bare-metal Qubes OS 4.3.2. Build, lint and unit tests again on 16 Dec: Claude Opus 5.5, this lane.
- Reviews: council RESUBMIT-gui-daemon-198 rounds 1 to 5 (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2); shape round RESUBMIT-V3-gui-daemon-PR-198 round 1 on tree `8d6de2cc`, GPT 6.3 Astra, ship.
- PR text: Claude Opus 5.5 in a clean writer context (prose_writer.py), then the cut-only round named in the queue item.
- Checked by hand: nothing.
