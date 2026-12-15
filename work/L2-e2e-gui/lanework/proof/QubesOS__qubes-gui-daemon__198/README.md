# qubes-gui-daemon#198: microphone detach while the qube stalls reading, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/198, head `be749abed847`, tested as a backport onto `release4.3` (= `v4.3.20`; `8928a60c`, cherry-picks cleanly) and compared with the official 4.3.20 RPMs.

When a qube with the microphone attached stops reading its record vchan, dom0's `pacat-simple-vchan` blocks in the vchan write. `qvm-device mic detach` returns at once, but pacat only sees the detach about 8 seconds later: until then `/audio-input/<qube>` stays `1` and the dom0 capture stream keeps recording. With the PR pacat handles the detach within 2-30 ms.

| qube reads its record vchan slowly (64 B per 100 ms) or not at all for 14 s, then fast; mic detached after 3 s of `0x11` audio, then 5 s of `0x5A` audio injected | official 4.3.20 | 4.3.20 + PR |
|---|---|---|
| `/audio-input/e2e-l2-aud` back to `0` after the detach, slow reader | 7618, 7927, 7693 ms | 2, 14 ms |
| same, reader stalled completely | 7971, 7945, 7940 ms | 30, 17 ms |
| audio captured after the detach (`0x5A`) that reached the qube | 881,852 bytes in 1 of 6 runs (`t198d.log`, slow reader), 0 in the other 5 | 0 in 4 runs |
| audio captured before the detach (`0x11`) still delivered after it, slow reader | 371,552 and 431,766 bytes | 128 bytes |

So the delayed detach is repeatable; the leak of audio captured after the detach happened once here and depends on how much PipeWire buffers while pacat is blocked.

Regression with the PR build and the qube's real PipeWire agent (`pipewire-qubes`): `parecord` in the qube recorded 524,288 bytes while dom0 played the `0x11` pattern into the default source (265,952 of them `0x11`), `paplay` played 3 s, and pacat logged "Setting audio-input to disabled" and "rec stream terminated" on detach and kept running.

An earlier run with RPMs built from `main` (`4d8c251`) and from the PR head gave the same picture: `/audio-input` stayed `1` for 7.2-7.3 s with `main` and 33 ms with the PR (`t198b`/`t198c`, in the #200 proof).

## How the test was run

- `e2e-l2-aud` is a throwaway AppVM with `audiovm` = dom0. Its PipeWire agent was stopped and `l2pa_guest` (source in this folder, built against `libvchan`) took its place on the audio vchans: it sends `SOURCE_START`, reads the record vchan at the given rate, and counts the bytes by value. This stands in for a compromised qube.
- dom0: `pacat-simple-vchan -l <domid> e2e-l2-aud` as the desktop user (as `qvm-start-daemon` starts it). `painject.py` played a constant byte pattern into PipeWire's default source (`0x11` while attached, `0x5A` after the detach). `qvm-device mic attach/detach` did the attach and detach; `/audio-input/e2e-l2-aud` was sampled every 20 ms with `qubesdb-read`.
- RPMs from `rpm_spec/gui-daemon.spec.in` (Fedora 41 container, Qubes R4.3 repositories): `4.3.20-1.gd43p198`, installed with `rpm -Uvh` over the official 4.3.20 set and switched back for each stock run; the official RPMs were reinstalled at the end (header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, `pipewire-1.2.8-1.fc41`, `pipewire-pulseaudio-1.2.8-1.fc41`, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Files

`t198e.log` (2 rounds of stock vs PR, both reader modes, and the regression), `t198d.log` (the stock-only run with the post-detach leak; both logs without pacat's per-chunk timestamp lines), `t198e.sh`, `t198d.sh`, `l2pa_guest.c`, `painject.py`, `trace-*.txt`, `traces.md`.

## Not covered

A separate `sys-audio` qube; legacy PulseAudio in dom0.
