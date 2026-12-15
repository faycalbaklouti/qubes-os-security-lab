# qubes-gui-daemon#200: with the PR, the dom0 audio daemon no longer aborts on late cork commands and batches command floods

The audio daemon that dom0 runs for a qube aborts when the qube sends cork commands after it has closed its playback channel. It also handles every command of a flood separately. With the pull request it ignores cork commands once the playback stream is gone, and it acts once per batch. The pull request calls this a resource and stability fix only.

Both builds ran as installed RPMs in dom0 of Qubes OS 4.3.2 on physical hardware. A test program in the qube spoke the audio protocol, as a compromised qube could. The logs are [`t198.log`](t198.log) and [`t198b.log`](t198b.log).

Pull request: [QubesOS/qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200). The test used its head `91b48a02a2d0c0a47007382fb83bb1f895e35afb` unchanged. Its base is `main` at `4d8c2519`.

## Result

The daemon is `pacat-simple-vchan`. It serves the qubes whose audio qube is dom0. The builds are RPMs of `main` at 4d8c251 and of the PR head 91b48a02.

### The qube closes its playback vchan, then sends CORK/UNCORK

| Build | What happened |
|---|---|
| `main` | aborts, exit 134, core dump |
| PR | exits on the closed vchan the normal way, no core dump |

The abort message is `Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.` The normal exit is exit 1, as in every other run of this harness. The lines are in [`trace-1-postdrain.txt`](trace-1-postdrain.txt).

### The qube sends 500,000 UNCORK commands

| Measured | `main` | PR |
|---|---|---|
| Time to consume | 49.3 s | 0.17 s |
| Uncork log lines | 500,000 | 488 |
| RSS in kB, at start -> highest sample | 10,264 -> 66,368 | 6,444 -> 6,444 |

The log lines counted are `Stream uncork`. RSS was sampled every 0.2 s while the qube was connected, and the PR build consumed the flood in 0.17 s, less than one sampling interval. The lines are in [`trace-2-flood.txt`](trace-2-flood.txt).

### Normal use

The PR build was also run with the qube's real PipeWire agent: playback with `paplay`, and recording with `parecord` while the microphone was attached. The playback stream was created. The qube recorded 589,824 bytes, with 321,912 bytes of the injected 0x11 test signal. pacat kept running. The build of `main` was not run in this check. The lines are in [`trace-3-regression.txt`](trace-3-regression.txt).

## How the test was run

1. The test qube is on the `fedora-44-xfce` template, with `audiovm=dom0` and no network.
2. For the two protocol cases its PipeWire services are masked. `l2pa_guest` serves the audio vchans on ports 4713/4714, the way the qube's agent does. Its source is [`l2pa_guest.c`](l2pa_guest.c), a C program. It is built with `-Wall -Wextra -Werror` against `qubes-libvchan-xen`.
3. The regression uses `pipewire-qubes`, the qube's own agent.
4. In dom0, `pacat-simple-vchan -l <domid> <qube>` is started as the desktop user with the arguments that `qvm-start-daemon` uses.
5. dom0 audio is PipeWire 1.2.8 with its Dummy Output. [`painject.py`](painject.py) plays a constant-byte test signal into it, which the monitor source records.
6. Both builds are RPMs made from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories. Each was installed over the stock `qubes-audio-daemon-4.3.20` set. Afterwards the official RPMs were reinstalled: the header SHA-256 matches and `rpm -V` is clean.

## Environment

- Qubes OS 4.3.2 on physical hardware, with Xen `4.19.6-7` and dom0 kernel `6.18.64-1.qubes.fc41`.
- dom0 audio packages: `pipewire-pulseaudio-1.2.8` and `pulseaudio-libs-17.0`.
- Kernel samepage merging (KSM) was off in dom0, which matters for the RSS numbers.
- This run did not check the dom0 packages against the `current` and `security-testing` repositories.

## Files

- [`t198.log`](t198.log): the post-drain case, the first part of the run. Its script is [`t198.sh`](t198.sh).
- [`t198b.log`](t198b.log): the flood case and the regression, with peak RSS sampled every 0.2 s. Its script is [`t198b.sh`](t198b.sh).
- `trace-*.txt` in [this folder](./): the three parts quoted above. [`traces.md`](traces.md) holds the same parts.
- Post-drain case, pacat logs: [`pacat-200pd-gdmain.log`](pacat-200pd-gdmain.log) and [`pacat-200pd-gd200.log`](pacat-200pd-gd200.log).
- Post-drain case, guest logs: [`200-pd-guest-gdmain.log`](200-pd-guest-gdmain.log) and [`200-pd-guest-gd200.log`](200-pd-guest-gd200.log).
- Flood case, pacat logs: [`pacat-200bf-gdmain.head-tail.log`](pacat-200bf-gdmain.head-tail.log) and [`pacat-200bf-gd200.log`](pacat-200bf-gd200.log). The stock flood log, with 500,000 lines, is cut to its head and tail.
- Flood case, guest logs: [`200b-flood-guest-gdmain.log`](200b-flood-guest-gdmain.log) and [`200b-flood-guest-gd200.log`](200b-flood-guest-gd200.log).
- [`pacat-reg-gd200.log`](pacat-reg-gd200.log): the pacat log of the regression.
- [`l2pa_guest.c`](l2pa_guest.c) and [`painject.py`](painject.py): the test programs.

In the file names, `gdmain` stands for the build of `main`. The suffix `gd200` stands for the PR build.

## Not covered

- A separate audio qube such as `sys-audio`.
- Legacy PulseAudio in dom0.
- The full size of the flood. The RSS growth on `main` here is +56 MB for 500,000 commands. That is smaller than the container number in the PR for 2,000,000 commands. Only 500,000 were sent, to keep dom0 safe.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
