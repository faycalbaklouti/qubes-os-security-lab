### Qubes OS release

R4.3 (`qubes-audio-daemon-4.3.20-1.fc41`), and the same code is on `main`

### Brief summary

A compromised qube that the user attached the microphone to can keep receiving live microphone audio from dom0 after the user detaches it. The qube controls how fast it reads the recorded audio, and reading slowly is enough. `qvm-device` and the tray show the microphone as detached. Reproduced on bare-metal Qubes OS 4.3.2: a qube reading 37 kB/s still received all 5 s of audio played after the detach.

### Steps to reproduce

1. Create a qube `mic-test` from `fedora-44-xfce` with dom0 as its audio qube, and stop PipeWire in it.
2. In `mic-test`, build the [test program](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/kit/pa_guest.c) and run `pa_guest mic 70 6 3724`. It serves the two audio vchans, asks to record and reads 3724 bytes every 100 ms.
3. In dom0, run `qvm-device mic attach mic-test dom0:mic` and play a sound.
4. In dom0, run `qvm-device mic detach mic-test dom0:mic`, then play a different sound for 5 s.
5. The test program counts the bytes of each sound that reach the qube. In dom0, watch `qubesdb-read /audio-input/mic-test`.

### Expected behavior

No audio recorded after the detach reaches the qube, and `/audio-input/mic-test` immediately becomes `0`.

### Actual behavior

The qube receives the whole 5 s played after the detach, and `/audio-input/mic-test` stays `1` for 64 s.

### Additional information

On reattachment, a qube that read nothing received all 3.0 s of audio recorded while detached.

`qvm-device mic detach` only writes `/audio-input-config/<qube> = 0` to QubesDB. Only `pacat-simple-vchan` stops recording. It sends recorded audio with a [blocking `libvchan_write()`](https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/pulse/pacat-simple-vchan.c#L356-L400), so while the qube reads slowly it doesn't handle that QubesDB change, and the recording stream stays connected. QubesOS/qubes-gui-daemon#198 stops these writes from blocking, so the detach disconnects the recording stream right away.

Workaround: shut down the qube after detaching the microphone.

<details><summary>pacat-simple-vchan built from main (4d8c2519ec) on bare-metal Qubes OS 4.3.2, slow reader</summary>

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

`0x11` is the sound played before the detach and `0x5a` the one played after it. `x5a` counts the bytes of the second sound that reached the qube.

</details>

Full logs, other cases and runs with the PR are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md).

Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
