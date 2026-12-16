# FACTS: QubesOS/qubes-issues#11368 (issue body rewrite, kind sec:mid, template Bug report)

- Title (unchanged, for context only): Qube can keep recording from a detached microphone by reading slowly [sec:mid]
- What the user sees: after `qvm-device mic detach` (or detaching in the tray), `qvm-device` and the tray show the microphone as detached, but a qube that reads its recorded audio slowly, or pauses, still receives audio recorded after the detach.
- Security grounds, attacker: a compromised qube that the user attached the microphone to; it controls its side of the audio vchan, so it decides how fast it reads.
- Security grounds, boundary: it keeps getting live audio from dom0's microphone after the user has taken the device away from it in dom0.
- Security grounds, precondition: the user attached `dom0:mic` to the qube at least once and then detached it, with dom0 as the audio qube (the default).
- Security grounds, shown: on bare-metal Qubes OS 4.3.2 with `qubes-audio-daemon-4.3.20-1.fc41`, a test program in the qube that read 37 kB/s received 881,852 bytes (5.0 s) of audio played only after the detach, and `/audio-input/<qube>` in QubesDB went to `0` only 64 s after the detach.
- Also shown, same run: a qube that read nothing, then was attached again and read, got all 529,052 bytes (3.0 s) of audio recorded while it was detached.
- Steps (1): Create a qube `mic-test` from `fedora-44-xfce` with dom0 as its audio qube, and stop PipeWire in it.
- Steps (2): In `mic-test`, build and run the test program from the proof page as `pa_guest mic 70 6 3724`; it serves the two audio vchans, asks to record and reads 3724 bytes every 100 ms: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/kit/pa_guest.c
- Steps (3): In dom0 run `qvm-device mic attach mic-test dom0:mic`, play a sound, run `qvm-device mic detach mic-test dom0:mic`, then play a different sound for 5 s.
- Steps (4): The test program counts the bytes of each sound; in dom0 watch `qubesdb-read /audio-input/mic-test`.
- Expected (observation to state): no audio recorded after the detach reaches the qube, and `/audio-input/mic-test` becomes `0` right after the detach.
- Actual (observation): the qube receives the whole 5 s played after the detach, and `/audio-input/mic-test` stays `1` for 64 s.
- Cause pointer (one permalink): `pacat-simple-vchan` sends recorded audio with a blocking `libvchan_write()`, so while the qube reads slowly it doesn't handle the QubesDB change that `qvm-device mic detach` writes, and the recording stream stays connected: https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/pulse/pacat-simple-vchan.c#L356-L400
- `qvm-device mic detach` only writes `/audio-input-config/<qube> = 0` to QubesDB; `pacat-simple-vchan` is the only place that stops the recording.
- Workaround: shut down the qube after detaching the microphone.
- Affected releases: Qubes OS 4.3 (`qubes-audio-daemon-4.3.20`); the same code is on `main` at `4d8c2519ec`.
- Our open PR with the fix: QubesOS/qubes-gui-daemon#198 (it carries the explanation and the before and after runs).
- Proof page (published): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md
- Fold (one, the observed stock run; decisive lines, copy exactly; summary line "Stock pacat-simple-vchan (4d8c2519ec) on bare-metal Qubes OS 4.3.2, slow reader"):
```
-- rcmain-slow37k-long: guest 'mic 70 6 3724'
   20:52:25.735 mic attached
   inject 0x11 3.0 s done in 3.04 s
   20:52:29.494 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     RESULT total=2772992 x11=529080 x5a=881852 frames=693248 jumps=86
   /audio-input/mic-test after the detach: detach+64178 ms (values seen: 1 0 )
```
- Fold note, one line under the block: `0x11` is the sound played before the detach and `0x5a` the one played after it; `x5a` counts the bytes of the second sound that reached the qube.
- Below the fold, one line: the full logs, the other cases and the runs with the PR are on the proof page.
- Last line of the body, exactly: Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
