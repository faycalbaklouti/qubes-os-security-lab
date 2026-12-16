A compromised qube with the microphone attached can keep receiving audio recorded after the user detaches it in dom0. The qube controls how fast it reads its record vchan, and reading slowly or not at all is enough. I showed this on Qubes OS 4.3.2 with dom0 packages built from `main`. A qube reading 37 kB/s got all 5 s of audio played after detach. Detach took 64 s. A qube that stopped reading across detach and reattach got the 3 s recorded in between. With this change the qube got no audio in either case, and detach took effect within 30 ms. Qubes OS 4.3 is affected as well.

With the default `-b`, pacat-simple-vchan waits inside `libvchan_write()` while the qube doesn't read. It misses the QubesDB change on detach, so the recording stream stays connected.

The record vchan is now non-blocking. `send_rec_data()` writes what fits, and `vchan_rec_callback()` sends the queued audio when the qube reads. The main loop can then handle detach. `-b` still discards nothing while the queue has room, which is why 9795a4e made blocking the default (QubesOS/qubes-issues#8887). Checking QubesDB before each blocking write would stop the audio but still block the main loop while the qube doesn't read.

The playback vchan is also non-blocking so reads can't stall the main loop. Reads already wait for data readiness, so behaviour is unchanged for qubes following the protocol. This follows from libxenvchan's code; no test showed a blocked playback read on `main`.

After a long stall, the qube first gets queued audio up to the stream's `maxlength` (4 MiB with PipeWire, about 24 s).

The `-b` help line still says "always block on vchan I/O". `-b` still waits for the qube rather than discarding audio. Should the wording change?

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with PipeWire 1.2.8 in dom0. I installed dom0 packages from `main`, this tree and `main` again, in that order. A test program replaced the qube's audio agent and read slowly or not at all while dom0 played marker bytes before and after `qvm-device mic detach`. The qube's own PipeWire agent (record, play, detach, attach, a 30 s stop), `-n`, a PipeWire restart in dom0 and the repository's microphone tests (9 of 9) behaved the same on both builds. I didn't test the older PulseAudio agent itself (only its ring sizes), an AudioVM other than dom0, or `qubes.tests.integ.audio`; full logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md.

| Case | `main` | this change | `main` again |
|---|---|---|---|
| Slow reader, 5 s played after the detach: bytes the qube got | 881,852 | 0 | 881,850 |
| Same case: detach took effect after | 64,178 ms | 24 ms | 64,043 ms |
| No reads, detach, 3 s, attach again: bytes the qube got | 529,052 | 0 | 529,052 |

</details>

<details><summary>Decisive lines</summary>

`rcmain` is `main` and `rc198` is this change. `x5a` counts bytes the qube received from audio played after detach. The qube read 3724 bytes every 100 ms for 70 s.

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

</details>

Fixes QubesOS/qubes-issues#11368

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.
