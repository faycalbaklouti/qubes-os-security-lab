A compromised qube that has the microphone attached can keep getting recorded audio after the user detaches the microphone in dom0. It controls how fast it reads its record vchan, and reading slowly, or not at all, is enough. I showed this on Qubes OS 4.3.2 with dom0 packages built from `main`. A qube that read 37 kB/s got the 5 s of audio played after the detach, and the detach took effect only after 64 s. A qube that read nothing while the microphone was detached and attached again got the 3 s recorded in between. With this change it got none in both cases, and the detach took effect within 30 ms. Qubes OS 4.3 is affected as well.

With the default `-b`, pacat-simple-vchan waits inside `libvchan_write()` while the qube doesn't read. Because of that, it doesn't see the QubesDB change from the detach, and the recording stream stays connected.

This change opens the record vchan in non-blocking mode, and `send_rec_data()` writes only what fits. The rest waits in the recording stream's queue, and `vchan_rec_callback()` sends it when the qube reads. This way pacat-simple-vchan stays in its main loop and handles the detach. `-b` still discards nothing while the queue has room, which is why 9795a4e made blocking the default (QubesOS/qubes-issues#8887). Checking QubesDB before each blocking write would also stop the audio, but pacat-simple-vchan would still be blocked while the qube doesn't read.

The playback vchan is non-blocking now too, so a playback read can't stall the main loop either. pacat-simple-vchan reads it only when data is ready, so nothing changes for a qube that keeps to the protocol. I based this part on reading libxenvchan. No run showed a blocked playback read on `main`.

One behaviour changes. After a long stall, the qube first gets the audio queued in the meantime, up to the stream's `maxlength` (4 MiB with PipeWire, about 24 s of audio). After 35 s without reads, the qube got 4,777,984 bytes, against 608,256 on `main`.

The `-b` help line still says "always block on vchan I/O". I left it as it is, because `-b` still selects waiting for the qube over discarding. Please say if you want other wording.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with PipeWire 1.2.8 in dom0. I installed dom0 packages built from `main`, from this tree and from `main` again, in turn. A test program in a test qube took the place of the audio agent and read the recorded audio slowly or not at all, while dom0 played marker bytes before and after `qvm-device mic detach`. The qube's own PipeWire agent (record, play, detach, attach, a 30 s stop), `-n`, a PipeWire restart in dom0 and the repository's microphone tests (9 of 9) behaved the same on both builds. I didn't test the older PulseAudio agent itself (only its ring sizes), an AudioVM other than dom0, or `qubes.tests.integ.audio`; full logs are at PROOF_URL.

| Case | `main` | this change | `main` again |
|---|---|---|---|
| Slow reader, 5 s played after the detach: bytes the qube got | 881,852 | 0 | 881,850 |
| Same case: detach took effect after | 64,178 ms | 24 ms | 64,043 ms |
| No reads, detach, 3 s, attach again: bytes the qube got | 529,052 | 0 | 529,052 |

</details>

<details><summary>Decisive lines</summary>

`rcmain` is `main` and `rc198` is this change. `x5a` is the bytes of audio played after the detach that the qube received. The qube read 3724 bytes every 100 ms for 70 s.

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
