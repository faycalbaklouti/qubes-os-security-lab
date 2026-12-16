# qubes-gui-daemon#200, revision of 15 Dec 2026: cork commands and the audio daemon, on real hardware

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/200. The tested revision is two commits on `main` 4d8c2519, in one file, with 15 insertions and 7 deletions. Its tree is `ef5f0f0a42de734ceec6790e2cba60d2136fb5d6`.

The audio daemon of a qube, `pacat-simple-vchan`, aborts with a core dump when the qube sends CORK or UNCORK after closing its playback vchan. It also never releases the operation that each cork request returns, so a qube that keeps sending UNCORK makes it grow. With the revision neither happens, and playback and recording through the qube's own PipeWire agent work as before.

## Result

A test program in a throwaway qube serves the two audio vchans in place of the qube's agent ([`kit/l2pa_guest.c`](kit/l2pa_guest.c)). The daemon runs in dom0 with the arguments `qvm-start-daemon` uses.

| Case | `main` 4d8c2519 | revision | `main` again |
|---|---|---|---|
| The qube closes its playback vchan, then sends only CORK | `Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.`, exit 134, core dump | no abort | aborts as on `main` |
| The same with only UNCORK | `Assertion 's' failed at ../src/pulse/stream.c:2312, function pa_stream_cork(). Aborting.`, exit 134, core dump | no abort | aborts as on `main` |
| RSS of the daemon before and after 5 rounds of 100,000 UNCORK | 11,180 kB, then 60,860 kB | 14,840 kB, then 14,840 kB | 14,724 kB, then 64,812 kB |

RSS was read 3.5 s after each round, during a 4 s pause:

| Build | before | round 1 | round 2 | round 3 | round 4 | round 5 |
|---|---|---|---|---|---|---|
| `main` | 11,180 | 12,868 | 26,888 | 38,720 | 48,540 | 60,860 |
| revision | 14,840 | 14,840 | 14,840 | 14,840 | 14,840 | 14,840 |
| `main` again | 14,724 | 16,684 | 28,648 | 40,984 | 54,124 | 64,812 |

After the playback vchan closes, the revision logs the commands and goes on. With only UNCORK it starts over and waits for the qube's agent (still running after 15 s). With only CORK it starts over and then exits with status 1 (`libvchan_client_init_async_finish: Invalid argument`), because the test program that served the vchans had gone. Every run in which that program exits ends this way.

Normal use, in a fresh qube with its own PipeWire agent ([`logs/t200r.log`](logs/t200r.log)), on the revision and on `main`:

- Two playbacks with a pause. The daemon's log shows the cork and uncork between them.
- The microphone attached, a 5 s recording with the test signal injected into dom0's audio, then detached. The revision recorded 589,824 bytes, 327,724 of them the test signal. `main` again recorded 331,488 bytes of the signal.
- The qube's agent restarted. The daemon reconnected and played again, as the same process and with no core dump.

Build checks are in `build/`. The repository's full build with `-Werror` makes 12 compiler calls with 0 warnings, on `main`, on each commit, and on the branch merged with the queued revision of #198, which merges without a conflict. CI's `black` check leaves 4 files unchanged, and the Python unit tests pass 9 of 9.

## How it was run

- [`kit/t200w.sh`](kit/t200w.sh) runs the abort and flood cases for `main`, the revision and `main` again. [`kit/t200r.sh`](kit/t200r.sh) runs the normal-use check on the revision and `main` again. Both use [`kit/w2b-lib.sh`](kit/w2b-lib.sh) and run as root in dom0 under the host's package lock. The RPMs of each build replace the installed set, and the recorded 4.3.20-1 set comes back at the end (header SHA-256 match, `rpm -V` clean).
- The test signal is a constant byte played into dom0's audio by [`kit/painject.py`](kit/painject.py). The daemon records it from the monitor of the dummy output.
- Builds: [`kit/rpmb.sh`](kit/rpmb.sh) builds the RPMs from the repository's spec file, in the container from [`kit/Containerfile`](kit/Containerfile) and [`kit/Containerfile.builddeps`](kit/Containerfile.builddeps).

Two things in the harness went wrong and were handled by hand. The logs show both.

- In the revision's UNCORK case, the qube-side test program blocked in a vchan send after the daemon had closed the record vchan. It was stopped by hand after 22 minutes. The daemon was waiting for the qube's agent all that time, as designed.
- The first normal-use run of the revision ([`logs/t200r-first.log`](logs/t200r-first.log)) didn't get to run. In `t200w.sh` the daemon had been started right after the test program's vchans went away, and it exited before connecting (the same `Invalid argument`). In the first `t200r.sh` run the qube couldn't be created, because a cleanup by this lane was removing the same qube. In a fresh qube it connected at the first attempt (`logs/t200r.log`).

## Environment

Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6, PipeWire 1.2.8, pulseaudio-libs 17.0. KSM is off in this dom0, which matters for the RSS numbers. The throwaway qube uses the fedora-44-xfce template.

## Not covered

- A separate AudioVM (sys-audio).
- The daemon's reconnect to a restarted dom0 audio server. In that window more calls with a NULL stream remain, and they need a separate change.

## Files

The abort and flood cases are in `logs/t200w.log`, with the daemon's log of each case beside it. The three flood logs are cut to their first and last lines, since they have one line per command. The normal-use runs are in `logs/t200r.log` and `logs/t200r-first.log`. Build logs are in `build/`, scripts in `kit/`, checksums in `SHA256SUMS`.

Models used: finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
