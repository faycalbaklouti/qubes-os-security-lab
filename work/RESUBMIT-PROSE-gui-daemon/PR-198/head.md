A qube can keep getting microphone audio after the user detaches the microphone, if it reads the recorded audio slowly or not at all.

Security grounds: a compromised qube controls how fast it reads its recorded audio. If it has the microphone, this lets it get audio recorded after the user took the microphone away in dom0 (`qvm-device mic detach` or the devices widget). Attaching the microphone is a per-qube choice, off by default. The runs below showed it on Qubes OS 4.3.2: on `main` the qube got all 5 s of audio played after the detach.

While the qube doesn't read, `pacat-simple-vchan` waits in a blocking `libvchan_write()`. It sees the detach in QubesDB only when the qube reads at normal speed again, 64 s later in the longest test. With this change both vchans are non-blocking. Recorded audio that doesn't fit waits in the recording stream's queue until the qube reads, so `-b` still discards nothing while that queue has room. On the playback side this keeps a read from stalling the main loop too. That part comes from reading libxenvchan, and no run showed a blocked playback read on `main`.

Tested on bare-metal Qubes OS 4.3.2 with RPMs of `main`, this change and `main` again. A test program stood in for the qube's audio agent:

| Test program in the qube | `main` | this change | `main` again |
|---|---|---|---|
| Reads 37 kB/s: bytes it gets of a 5 s marker played after the detach | 881,852 | 0 | 881,850 |
| Same case: ms until the detach takes effect | 64,178 | 24 | 64,043 |
| Reads nothing; detach, 3 s marker, attach again: marker bytes it gets | 529,052 | 0 | 529,052 |

The older PulseAudio agent's ring sizes give the same results. With the qube's own PipeWire agent, recording works on both builds, also after a detach and attach, and `paplay` runs without an error. Both builds also discard as before with `-n`, recover from a PipeWire restart in dom0 and pass the Python microphone tests. The build with `-Werror` and the lint pass, also with #200 on top. Runs, logs and test kit: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md).

There is one behaviour change: after a long stall the qube first gets the audio queued meanwhile, up to the recording stream's `maxlength` (4 MiB here, about 24 s). pacat-simple-vchan holds that queue in memory (12.9 MB RSS after a 35 s stall, 6.6 MB before it). I didn't test the older PulseAudio agent itself, only its ring sizes. The commit cherry-picks cleanly onto `release4.3`.

Should the `-b` and `-n` help texts ("always block" and "never block on vchan I/O") change, now that neither waits in the vchan? Should the recording stream get a smaller `maxlength`?

In the logs, `x11` and `x5a` count the marker bytes played before and after the detach.
