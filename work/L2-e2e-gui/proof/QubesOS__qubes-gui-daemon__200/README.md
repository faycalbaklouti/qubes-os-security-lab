# qubes-gui-daemon#200: pacat-simple-vchan post-drain cork and command floods, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/200, head `91b48a02a2d0c0a47007382fb83bb1f895e35afb` (tested unchanged), base `main` `4d8c2519`.

dom0's `pacat-simple-vchan` (the audio daemon for qubes whose AudioVM is dom0) aborts when a qube sends `CORK`/`UNCORK` after closing its playback vchan, and it handles every one of a flood of commands separately. With the PR it ignores cork commands once the playback stream is gone and acts once per batch.

| Case (a test program in the qube speaks the audio vchan protocol) | `main` 4d8c251 RPM | PR 91b48a02 RPM |
|---|---|---|
| close playback vchan, then send CORK/UNCORK | `Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.`, exit 134, core dump | exits on the closed vchan the normal way (exit 1, as in every other run of this harness), no core dump |
| 500,000 UNCORK commands | 49.3 s to consume, 500,000 `Stream uncork` log lines, RSS 10,264 -> 66,368 kB | 0.17 s, 488 `Stream uncork` lines, RSS 6,444 kB unchanged |
| regression: the qube's real PipeWire agent, playback with `paplay` and mic recording with `parecord` (mic attached) | n/a | playback stream created; the qube recorded 589,824 bytes with 321,912 bytes of the injected 0x11 test signal; pacat kept running |

## Setup

- Test qube `e2e-l2-aud` (fedora-44-xfce, `audiovm=dom0`, no network). For the protocol cases its PipeWire services are masked and `l2pa_guest` (C, `l2pa_guest.c`, built with `-Wall -Wextra -Werror` against `qubes-libvchan-xen`) serves the audio vchans (ports 4713/4714) the way the qube's agent does; that stands in for a compromised qube. The regression uses the qube's own `pipewire-qubes` agent.
- dom0's `pacat-simple-vchan -l <domid> <qube>` is started as the desktop user with the same arguments `qvm-start-daemon` uses. dom0 audio is PipeWire 1.2.8 with its Dummy Output; `painject.py` plays a constant-byte test signal into it, which the monitor source records.
- Builds: RPMs from `rpm_spec/gui-daemon.spec.in` (Fedora 41 container, Qubes R4.3 repositories), installed over the stock `qubes-audio-daemon-4.3.20` set and restored afterwards (official RPMs reinstalled, header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, Xen `4.19.6-7`, dom0 kernel `6.18.64-1.qubes.fc41`, `pipewire-pulseaudio-1.2.8`, `pulseaudio-libs-17.0`. KSM is off in this dom0 (relevant for the RSS numbers). Package freshness against `current` + `security-testing` was not checked.

## Files

- `t198.log` (post-drain case, first part of the run), `t198b.log` (flood case and regression, peak RSS sampled every 0.2 s), the per-case pacat and guest logs (`pacat-200pd-*`, `pacat-200bf-*`, `200-pd-guest-*`, `200b-flood-guest-*`, `pacat-reg-gd200.log`; the 500,000-line stock flood log is cut to its head and tail), `trace-*.txt`, `traces.md`, `l2pa_guest.c`, `painject.py`, `t198.sh`, `t198b.sh`.

## Not covered

A separate AudioVM (`sys-audio`) and legacy PulseAudio in dom0. The flood RSS growth on `main` here (+56 MB for 500,000 commands) is smaller than the PR's container number for 2,000,000 commands; only 500,000 were sent to keep dom0 safe.
