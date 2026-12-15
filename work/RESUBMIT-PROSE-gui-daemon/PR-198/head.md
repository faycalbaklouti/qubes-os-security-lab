A qube can keep getting audio from the microphone after the user detaches it, if the qube reads that audio slowly or not at all.

Security grounds: a compromised qube controls how fast it reads its recorded audio. If the user attached the microphone to it (a per-qube choice, off by default), it can get audio recorded after the user took the microphone away in dom0. The runs below showed this on bare-metal Qubes OS 4.3.2.

While the qube doesn't read, `pacat-simple-vchan` waits in a blocking `libvchan_write()`. It sees the detach only when the qube reads at normal speed again. With the patch both vchans are non-blocking. Recorded audio that doesn't fit waits in the queue of the recording stream until the qube reads, so `-b` still discards nothing while that queue has room. The playback vchan is non-blocking so that a read can't stall the main loop either. That part comes from reading libxenvchan, not from a run.

I installed RPMs built from `main`, from the patch and from `main` again in dom0, one after the other. A test program stood in for the qube's audio agent:

| Test program in the qube | `main` | with the patch | `main` again |
|---|---|---|---|
| Reads 37 kB/s: marker bytes it gets from the 5 s played after the detach | 881,852 (5.0 s) | 0 | 881,850 |
| Same case: ms until the detach takes effect | 64,178 | 24 | 64,043 |
| Reads nothing; detach, 3 s marker, attach again: marker bytes it gets | 529,052 (3.0 s) | 0 | 529,052 |

With the ring sizes of the older PulseAudio agent the results are the same, but I didn't test that agent itself. Both builds pass the same regression checks: recording with the qube's PipeWire agent, also after a detach and attach, `-n` discarding, a PipeWire restart in dom0 and the Python microphone tests. The build with `-Werror` and the lint pass, also with #200 applied, and the commit cherry-picks cleanly onto `release4.3`. Runs, logs and test kit: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md).

One behaviour changes: after a long stall the qube first gets the audio queued meanwhile, up to the `maxlength` of the recording stream (4 MiB here, about 24 s). pacat-simple-vchan keeps that queue in memory, so its RSS grew from 6.6 to 12.9 MB in a 35 s stall and then stayed flat. Should the recording stream get a smaller `maxlength`?

Should the help texts of `-b` and `-n` ("always block" and "never block on vchan I/O") change, now that neither option waits in the vchan?
