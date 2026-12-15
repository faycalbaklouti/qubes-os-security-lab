# qubes-gui-daemon#198: with the PR, a microphone detach took milliseconds instead of about 8 seconds in every run

A malicious qube that has the microphone attached can delay a detach by about 8 seconds. It only has to read its audio channel slowly or not at all, and dom0 keeps recording during that delay. In one of six runs, audio captured after the detach reached the qube. With the pull request backported to 4.3.20, dom0 handled the detach in 2 to 30 ms in all four runs.

This was shown on physical hardware with Qubes OS 4.3.2, where dom0 is the test qube's audio qube, as by default. A test program took the place of the audio agent in the qube, as a compromised qube could. The comparison is in [`t198e.log`](t198e.log). [`t198d.log`](t198d.log) has the run in which audio captured after the detach reached the qube.

Pull request: [QubesOS/qubes-gui-daemon#198](https://github.com/QubesOS/qubes-gui-daemon/pull/198), for issue [QubesOS/qubes-issues#11368](https://github.com/QubesOS/qubes-issues/issues/11368). Its head is `be749abed847`. It was tested as a backport onto `release4.3`. That branch is `v4.3.20`, at `8928a60c`. The commit cherry-picks cleanly. The comparison is with the official 4.3.20 RPMs.

## Result

When a qube with the microphone attached stops reading its record vchan, `pacat-simple-vchan` in dom0 blocks in the vchan write. `qvm-device mic detach` returns at once, but pacat sees the detach only about 8 seconds later. Until then `/audio-input/<qube>` stays `1` and the dom0 capture stream keeps recording.

In each run the microphone was detached after 3 s of `0x11` audio. Then 5 s of `0x5A` audio were injected. The qube read its record vchan slowly (64 B per 100 ms) or not at all for 14 s, then fast.

| Measured | official 4.3.20 | 4.3.20 + PR |
|---|---|---|
| Delay until the value is back at `0`, slow reader | 7618, 7927, 7693 ms | 2, 14 ms |
| Same delay, stalled reader | 7971, 7945, 7940 ms | 30, 17 ms |
| `0x5A` audio that reached the qube | 881,852 bytes in 1 of 6 runs, 0 in the other 5 | 0 in 4 runs |
| `0x11` audio still delivered after the detach, slow reader | 371,552 and 431,766 bytes | 128 bytes |

The value is `/audio-input/<qube>`. The `0x5A` audio was captured after the detach, the `0x11` audio before it. The run with 881,852 bytes is in [`t198d.log`](t198d.log), with the slow reader.

So the delayed detach is repeatable. The leak of audio captured after the detach happened once here. It depends on how much PipeWire buffers while pacat is blocked.

### Normal use

The PR build was also run with `pipewire-qubes`, the qube's real PipeWire agent. `parecord` in the qube recorded 524,288 bytes while dom0 played the `0x11` pattern into the default source. Of these, 265,952 bytes were the pattern. `paplay` played 3 s. On detach pacat logged "Setting audio-input to disabled" and "rec stream terminated", and it kept running.

### Earlier run with builds of `main`

An earlier run used RPMs built from `main` at `4d8c251` and from the PR head. It gave the same picture. `/audio-input` stayed `1` for 7.2-7.3 s with that build of main, and for 33 ms with the PR. The runs were called `t198b`/`t198c`. The first is published as [`t198b.log`](../QubesOS__qubes-gui-daemon__200/t198b.log) in the [record for QubesOS/qubes-gui-daemon#200](../QubesOS__qubes-gui-daemon__200/README.md), with 7312 ms and 33 ms. No log of `t198c` is published.

## How the test was run

1. The test qube is a throwaway app qube with `audiovm` = dom0. Its PipeWire agent was stopped.
2. `l2pa_guest` took the place of the agent on the audio vchans. It sends `SOURCE_START`, reads the record vchan at the given rate and counts the bytes by value. Its source, [`l2pa_guest.c`](l2pa_guest.c), is built against `libvchan`.
3. In dom0, `pacat-simple-vchan -l <domid> <qube>` ran as the desktop user, as `qvm-start-daemon` starts it.
4. [`painject.py`](painject.py) played a constant byte pattern into the default source of PipeWire. The pattern was `0x11` while attached and `0x5A` after the detach.
5. `qvm-device mic attach/detach` did the attach and the detach. `qubesdb-read` sampled `/audio-input/<qube>` every 20 ms.

The PR build is an RPM made from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories: `4.3.20-1.gd43p198`. It was installed with `rpm -Uvh` over the official 4.3.20 set and switched back for each stock run. At the end the official RPMs were reinstalled: the header SHA-256 matches and `rpm -V` is clean.

## Environment

- Qubes OS 4.3.2 on physical hardware, with Xen 4.19.6 and dom0 kernel `6.18.64-1.qubes.fc41`.
- dom0 audio: `pipewire-1.2.8-1.fc41` and `pipewire-pulseaudio-1.2.8-1.fc41`.
- Kernel samepage merging (KSM) was off in dom0, so it had no effect on the timing measured here.

## Files

- [`t198e.log`](t198e.log): 2 rounds of stock against PR, both reader modes, and the regression. Its script is [`t198e.sh`](t198e.sh).
- [`t198d.log`](t198d.log): the stock-only run with the leak after the detach. Its script is [`t198d.sh`](t198d.sh).
- `trace-*.txt` in [this folder](./): the two rounds and the stock leak. [`traces.md`](traces.md) holds the same parts.
- [`l2pa_guest.c`](l2pa_guest.c) and [`painject.py`](painject.py): the test programs.

Both logs leave out the per-chunk timestamp lines of pacat.

## Not covered

- A separate audio qube such as `sys-audio`.
- Legacy PulseAudio in dom0.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
