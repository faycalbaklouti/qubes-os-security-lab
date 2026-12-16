# qubes-gui-daemon#198, revision: the microphone stream follows a detach while the qube doesn't read

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/198. Tested: tree `8d6de2cc280870e02e35d5451f28c1c491e15bbf`, one commit on `main` `4d8c2519ec70`. It replaces the PR's first commit, whose record is [QubesOS__qubes-gui-daemon__198](../QubesOS__qubes-gui-daemon__198/README.md).

A qube that has the microphone attached can stop reading the recorded audio, or read it slowly. On `main`, `pacat-simple-vchan` then waits inside a vchan write and doesn't notice `qvm-device mic detach`: the recording stream stays connected, and audio recorded after the detach reaches the qube. With the revision the stream is disconnected within 30 ms of the detach, and no audio recorded after it arrives.

Qubes OS 4.3 is affected too. The [first record](../QubesOS__qubes-gui-daemon__198/README.md) of this PR shows the late detach with the official 4.3.20 packages.

## Result: three runs

Bare-metal Qubes OS 4.3.2. RPMs built from `main`, from the revision, and from `main` again were installed in dom0 one after the other. dom0 plays bytes `0x11` into the recorded source before `qvm-device mic detach` and bytes `0x5A` after it. A test program in the qube takes the place of the audio agent and counts both. `/audio-input/<qube>` is the state `pacat-simple-vchan` reports in QubesDB. The run reads it every 20 ms.

| Case | `main` | revision | `main` again |
|---|---|---|---|
| The qube reads 37 kB/s for 70 s. 5 s of `0x5A` are played after the detach. `0x5A` bytes the qube gets | 881,852 (5.0 s) | 0 | 881,850 |
| Same case: `/audio-input/<qube>` becomes `0` | 64,178 ms after the detach | 24 ms after the detach | 64,043 ms |
| The qube reads nothing. Detach, 3 s of `0x5A`, attach again, then the qube reads. `0x5A` bytes the qube gets | 529,052 (3.0 s) | 0 | 529,052 |
| The qube reads nothing for 14 s: `/audio-input/<qube>` becomes `0` | 8,227 ms after the detach, when the qube reads again | 12 ms after the detach | 8,104 ms |

The same three cases with the vchan ring sizes of the older PulseAudio agent (8192 bytes for recorded audio), still with the test program:

| Case | `main` | revision | `main` again |
|---|---|---|---|
| Slow reader, 70 s: `0x5A` bytes the qube gets; `/audio-input/<qube>` becomes `0` | 881,852; 64,500 ms after the detach | 0; 28 ms | 881,852; 64,521 ms |
| No reads, detach, attach again: `0x5A` bytes the qube gets | 529,052 | 0 | 529,052 |
| No reads for 14 s: `/audio-input/<qube>` becomes `0` | 8,725 ms after the detach | 20 ms | 8,149 ms |

In the last case 5 s of `0x5A` are played after the detach as well. On `main` the qube got all of it in the first run (881,852 bytes) and none in the run after the revision; with the revision it got none.

With the qube's own PipeWire agent, and `parecord` recording in the qube:

| Case | `main` | revision | `main` again |
|---|---|---|---|
| The agent is stopped (SIGSTOP) for 20 s; detach 12 s into the stop, 3 s of `0x5A`, then the agent continues: `/audio-input/<qube>` becomes `0` | 8,232 ms after the detach | 14 ms | 8,275 ms |
| Same case: `0x5A` bytes `parecord` gets | 0 | 0 | 0 |

With this agent the detach is late on `main` too, but no audio recorded after it reached the application in this run. The cases above with the test program show what a qube that controls its side of the vchan gets.

## Must keep working

Checked on `main` and on the revision in the same runs.

| Check | `main` | revision |
|---|---|---|
| Slow reader for 6 s (64 bytes per 100 ms), then fast, while a triangle wave is recorded: steps in the received wave | 7, where the injected wave starts | the same 7 |
| 2 s slow, 3 s without reads, then fast: steps; bytes read | 11, 4 of them in the first 10 frames read after the stall; 1,548,288 | 7, where the injected wave starts, none after the stall; 1,566,720 |
| The two triangle-wave checks with the older agent's ring sizes: steps | 9 and 9 | 7 and 7 |
| `-n` and no reads for 5 s: "Overrun: discarding" lines; bytes read afterwards | 216; 591,872 | 216; 591,872 |
| No reads for 35 s while recording: pacat memory (RSS); CPU time; bytes the qube gets afterwards | 6.5 MB, flat; 0.06 s; 608,256 | 6.6 MB growing to 12.9 MB, flat from 25 s on; 0.63 s; 4,777,984 |
| PipeWire restarted in dom0 while recording, then the test program restarted | pacat reconnects; recording stays paused until the qube asks again; the restarted program records 1,052,672 bytes | the same; 1,052,672 |
| The qube's own PipeWire agent: `parecord` for 5 s; again after detach and attach; `paplay` for 3 s | 524,288 bytes; 393,216 bytes; `paplay` ran its 3 s without an error | the same |
| The qube's own agent stopped for 30 s while `parecord` records, no detach: delay of a marker played 8 s after the agent continues, compared with one played before the stop | 11 ms more | 24 ms less |
| The qube's PipeWire stopped with SIGSTOP after recording stopped, detach: `/audio-input/<qube>` becomes `0` | after 26 ms | after 21 ms |
| The repository's Python microphone tests (`qubesguidaemon/tests`) | 9 of 9 pass | 9 of 9 pass |

One difference is expected. After 35 s without reads the test program gets 4,777,984 bytes with the revision and 608,256 bytes on `main`. `main` waits inside the write, and PipeWire drops what it can't deliver. The revision keeps the audio in the recording stream's queue, up to its `maxlength`, which is 4 MiB here (about 24 s of audio). With the qube's own agent a 30 s stop added no lasting delay on either build.

## How the test works

- In the qube, `kit/pa_guest.c` serves the two audio vchans (ports 4713 and 4714) in place of the qube's PipeWire, sends the "start recording" command and reads the record vchan at a set rate. That stands in for a compromised qube. With `PA_GUEST_RINGS=legacy` it uses the ring sizes of `module-vchan-sink.c` in qubes-gui-agent-linux.
- In dom0, `kit/painject2.py` plays the marker bytes into the default sink. The host has no microphone, so `dom0:mic` records the monitor of PipeWire's dummy sink.
- For the cases with the qube's own agent, `kit/recmark.py` reads the output of `parecord` in the qube and prints when each marker arrives.
- `pacat-simple-vchan` is the binary installed from the RPM (its sha256 is in each log), started as the desktop user with `-l <domid> <qube>`.
- Builds: `kit/rpmb.sh` builds the RPMs from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container. The logs call them `rcmain` (`main`) and `rc198` (the revision). They are installed with `rpm -Uvh --oldpackage`. At the end of each run the official 4.3.20-1 packages are installed again and `rpm -V` is clean.
- `make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check` pass on `main`, on the revision, and on the revision with qubes-gui-daemon#200 on top (`logs/ci-checks.txt`). The repository has no C tests.

## Environment

One bare-metal Qubes OS 4.3.2 dom0, Xen 4.19.6, kernel 6.18.64, KSM off, PipeWire 1.2.8 with `pipewire-pulseaudio`. The stock package is `qubes-audio-daemon-4.3.20-1.fc41`. Qube: `fedora-44-xfce`, no network, PipeWire 1.6.12, `pipewire-qubes-4.3.21-1.fc44`. Runs of 14 Dec 2026, 20:51 to 22:10 UTC. The logs name the qube `mic-test`. On the shared host it had a longer unique name. Host, qube and directory names were replaced in the logs and in the kit files, so the kit files' checksums differ from those the logs print.

The builds in the logs are commit `7395373bc165`. The commit that is submitted has the same tree and a reworded message.

## Files

- `logs/run-main-revision-main.log`: the three runs and the must-keep list with the test program. `logs/run-real-agent.log`: the cases with the qube's own agent. `logs/run-legacy-rings.log`: the cases with the older agent's ring sizes.
- `logs/cases/`: for each case the test program's output (`g-*`), pacat's log (`pacat-*`) and the QubesDB poll (`qdb-*`).
- `logs/ci-checks.txt`, `logs/pytest-mic.log`, `logs/build/`: build, lint, Python tests and RPM build output.
- `logs/ci-checks-2026-12-16.txt`: the build with `-Werror`, black and the microphone tests run again on `main` and on the submitted commit, on 16 Dec 2026.
- `kit/`: the run scripts, the test program and the build scripts. `patches/`: the commit as a patch.
- `traces.md`: the same runs as folds, ready for the PR text.

## Not covered

- The older PulseAudio agent itself (`pulseaudio-qubes`) in a template that uses it. Only its ring sizes were used, with the test program.
- `qubes.tests.integ.audio`.
- An AudioVM other than dom0, PulseAudio instead of PipeWire in dom0, and a real microphone.
- Debian-based qubes. The real-agent checks used a Fedora 44 qube.
- A qube that floods vchan events to keep `pacat-simple-vchan` from reading the QubesDB watch. That is present on `main` and is not changed here.
- The playback vchan is opened non-blocking too. That part comes from reading libxenvchan. No run showed a blocked playback read on `main`.
- `release4.3`: the commit cherry-picks cleanly onto it. The runs used builds of `main`.

No step was checked by hand.

Models used: finding by an earlier AI audit session whose model is not recorded, patch by Claude Opus 5.5 (the record path) and Claude Fable 5.2 (the playback flag, the comments, the commit message), verification by Claude Opus 5.5 and Claude Fable 5.2 (the lab runs of 14 Dec) and Claude Opus 5.5 (build, black and microphone tests again on 16 Dec), review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2 (plan, patch and shape rounds of 14 Dec) and GPT 6.3 Astra (shape round on the submitted tree, 16 Dec), text of this page by Claude Fable 5.2 with additions by Claude Opus 5.5, PR description by Claude Opus 5.5 with cuts by GPT 6.3 Astra.

Written with AI assistance.

<!-- models: QubesOS/qubes-gui-daemon#198 -->
## Models used for each step of QubesOS/qubes-gui-daemon#198

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | an earlier AI audit session; the attribution record has no entry, so its model is not recorded |
| patch and commit message | Claude Opus 5.5 (record path) and Claude Fable 5.2 (playback flag, comments, commit message), lane RESUBMIT-CODE-gui-daemon, 14 Dec |
| verification | lab runs by Claude Opus 5.5 and Claude Fable 5.2 (14 Dec, bare metal); build, black and microphone tests again by Claude Opus 5.5 (16 Dec, this lane) |
| review | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 (14 Dec council); GPT 6.3 Astra (16 Dec shape round) |
| text | Claude Opus 5.5 (prose_writer.py, clean context), cuts and reader test by GPT 6.3 Astra, two restored security grounds and the disclosure sentence by Claude Opus 5.5 (this lane) |
| decision facts push item proof readme update | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-gui-daemon#198 -->
