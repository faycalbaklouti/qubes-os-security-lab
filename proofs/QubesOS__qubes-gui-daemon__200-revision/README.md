# qubes-gui-daemon#200, revision of 16 Dec 2026: the audio daemon and cork commands

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/200. The revision is two commits on `main` 4d8c2519 in `pulse/pacat-simple-vchan.c`, 15 insertions and 7 deletions. Its tree is `ef5f0f0a42de734ceec6790e2cba60d2136fb5d6`.

A qube's audio daemon in dom0, `pacat-simple-vchan`, aborts with a core dump when the qube sends CORK or UNCORK after closing its playback vchan. It also never releases the operation that each cork request returns, so a qube that keeps sending UNCORK makes it use more and more memory. With the revision the daemon doesn't abort, its memory stays flat, and playback and recording through the qube's own PipeWire agent work as before.

## Result

A test program in a throwaway qube served the two audio vchans in place of the qube's agent ([`kit/l2pa_guest.c`](kit/l2pa_guest.c)). The daemon ran in dom0 with the arguments `qvm-start-daemon` uses.

| Case | `main` 4d8c2519 | revision | `main` again |
|---|---|---|---|
| The qube closes its playback vchan, then sends only CORK | `Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.`, exit 134, core dump | no abort, no core dump | aborts as on `main` |
| The same with only UNCORK | `Assertion 's' failed at ../src/pulse/stream.c:2312, function pa_stream_cork(). Aborting.`, exit 134, core dump | no abort, no core dump | aborts as on `main` |
| RSS of the daemon before and after 5 rounds of 100,000 UNCORK | 11,180 kB, then 60,860 kB | 14,840 kB, then 14,840 kB | 14,724 kB, then 64,812 kB |

RSS was read 3.5 s after each round, during a 4 s pause:

| Build | before | round 1 | round 2 | round 3 | round 4 | round 5 |
|---|---|---|---|---|---|---|
| `main` | 11,180 | 12,868 | 26,888 | 38,720 | 48,540 | 60,860 |
| revision | 14,840 | 14,840 | 14,840 | 14,840 | 14,840 | 14,840 |
| `main` again | 14,724 | 16,684 | 28,648 | 40,984 | 54,124 | 64,812 |

After the playback vchan closes, the revision logs the commands and goes on. With only UNCORK it starts over and waits for the qube's agent (still running after 15 s). With only CORK it starts over and then exits with status 1 (`libvchan_client_init_async_finish: Invalid argument`), because the test program that served the vchans had gone. Every run in which that program exits ends this way.

Normal use, in a fresh qube with its own PipeWire agent ([`logs/t200r.log`](logs/t200r.log)), on the revision and on `main`:

- Two playbacks with a pause between them. The daemon's log shows the cork and uncork between them.
- The microphone attached, a 5 s recording with a test signal played into dom0's audio, then detached. The revision recorded 589,824 bytes, 327,724 of them the test signal; `main` recorded 589,824 bytes, 331,488 of them the signal.
- The qube's audio agent restarted. The daemon reconnected and played again, as the same process and with no core dump.

## The tested build is this tree

The packages tested here were built on 15 Dec from a commit whose ID the build record doesn't resolve (`build/BUILT.txt`). The binary itself settles it. The tested RPM, `qubes-audio-daemon-4.4.0-1.w2b200.fc41`, was still on the test machine on 16 Dec. Its `pacat-simple-vchan` has the SHA-256 that the run's log records for the installed binary (`f108853dabcc5546...`), and its machine code (the `.text` section) is identical to a build of tree `ef5f0f0a` made on 16 Dec:

```
qubes-audio-daemon-4.4.0-1.w2b200.fc41.x86_64.rpm: file f108853dabcc5546 .text 36897b84dddbff73
qubes-audio-daemon-4.4.0-1.c2002.fc41.x86_64.rpm:  file 7ec54a59628cf35d .text 36897b84dddbff73   (tree ef5f0f0a, the PR's second commit)
qubes-audio-daemon-4.4.0-1.c2001.fc41.x86_64.rpm:  file 11848dc3beece68e .text e26abebd6384a198   (the PR's first commit)
qubes-audio-daemon-4.4.0-1.main.fc41.x86_64.rpm:   file 4dbddb4a5201d61d .text 59fadb201eb967a6   (main)
```

The whole files differ because each build embeds its own build ID; two builds of the same tree differ the same way.

## Builds

Every commit of the revision builds with the Makefile's `-Werror` and 0 compiler warnings (16 Dec, Fedora 41, `qubes-gui-common-devel` 4.4.0, from `rpm_spec/gui-daemon.spec.in`). The 15 Dec build logs are in `build/`: CI's `black` check leaves 4 files unchanged, and the Python unit tests pass 9 of 9.

## How it was run

- [`kit/t200w.sh`](kit/t200w.sh) runs the abort and flood cases for `main`, the revision and `main` again. [`kit/t200r.sh`](kit/t200r.sh) runs the normal-use check. Both use [`kit/w2b-lib.sh`](kit/w2b-lib.sh) and run as root in dom0 under the host's package lock. The RPMs of each build replace the installed set, and the recorded 4.3.20-1 set comes back at the end (header SHA-256 match, `rpm -V` clean).
- The test signal is a constant byte played into dom0's audio by [`kit/painject.py`](kit/painject.py). The daemon records it from the monitor of the dummy output.
- Builds: [`kit/rpmb.sh`](kit/rpmb.sh), in the container from [`kit/Containerfile`](kit/Containerfile) and [`kit/Containerfile.builddeps`](kit/Containerfile.builddeps).

Two things in the harness went wrong and were handled by hand; the logs show both. In the revision's UNCORK case the qube-side test program blocked in a vchan send after the daemon had closed the record vchan, and it was stopped by hand after 22 minutes; the daemon was waiting for the qube's agent all that time, as designed. The normal-use step at the end of `t200w.sh` didn't get to run for the revision (0 bytes recorded): the daemon had been started right after the test program's vchans went away and exited before connecting. The first `t200r.sh` run ([`logs/t200r-first.log`](logs/t200r-first.log)) couldn't create its qube. In a fresh qube it connected at the first attempt ([`logs/t200r.log`](logs/t200r.log)).

## Environment

Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6, PipeWire 1.2.8, pulseaudio-libs 17.0. KSM is off in this dom0, which matters for the memory numbers. The throwaway qube uses the fedora-44-xfce template.

## Not covered

- A separate audio qube (sys-audio).
- A restart of dom0's audio server. In that window other calls with a NULL stream remain; they need a separate change.
- The daemon still logs each command of a flood.

## Files

The abort and flood cases are in `logs/t200w.log`, with the daemon's log of each case beside it. The three flood logs are cut to their first and last lines, since they have one line per command. The normal-use runs are in `logs/t200r.log` and `logs/t200r-first.log`. Build logs are in `build/`, scripts in `kit/`, checksums in `SHA256SUMS`.

Written with AI assistance: AI agents ran these tests and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-gui-daemon#200 -->
## Models used for each step of QubesOS/qubes-gui-daemon#200

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution: found in the 9-12 Dec expansion passes; no record names the session) |
| verification | Claude Opus 5.5: bare-metal run of 15 Dec of this tree (lane RESUBMIT-CODE-gui-daemon-w2b, Claude Opus 5.5 by its notes; its transcript isn't on aws2) and of 12 Dec of the old head (lane L2-e2e-gui, session counts); binary match of the tested RPM with this tree on 16 Dec (this lane) |
| code | Claude Opus 5.5 (this lane, RESUBMIT-V3-gui-daemon-2; every changed line written in this session with the edit tool; transcript /srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl on aws2); design and test plan from lane RESUBMIT-CODE-gui-daemon-w2b; the old head's code: Claude Opus 5.5 (attribution, 36 of 45 added lines matched), replaced |
| review | GPT 6.3 Astra (actual model gpt-6.3-astra): this lane's plan, patch and shape rounds 1-3 (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-200), GPT 6.3 Astra and Gemini 4 Neon: lane w2b's councils of 15 Dec (by its proof README), Claude Opus 5.5: judge JQ3-L2a, 12 Dec (old head) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, from FACTS.md, the final diff and three merged maintainer PR bodies); cuts and reader test by GPT 6.3 Astra (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-200-body round 1); the disclosure sentence and the edits listed in that round's RESPONSES.md by Claude Opus 5.5 (this lane); the old body (Gemini 4 Neon and Claude Opus 5.5, attribution) is replaced |
| kind judgement | [bug:mid] from the orchestrator's brief (16 Dec); this lane's plan critic (GPT 6.3 Astra) agreed: bug, DoS only, no isolation break |
<!-- /models: QubesOS/qubes-gui-daemon#200 -->
