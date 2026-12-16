# Facts: QubesOS/qubes-gui-daemon#200 (revision of 16 Dec 2026)

Title: `pulse: avoid abort and leak on cork commands [bug:mid]` (old title: "pulse: guard post-drain cork and coalesce command floods").
Kind: bug, mid. No security claim: a qube can make its own audio daemon in dom0 abort, or make it use more and more dom0 memory; no isolation break was shown.

Two commits, one file (`pulse/pacat-simple-vchan.c`), 15 insertions, 7 deletions. (The PR's history is not part of the text: don't mention earlier versions.)

## Symptom (visible)

- A qube's audio daemon in dom0, `pacat-simple-vchan`, aborts with a core dump when the qube sends a CORK or UNCORK command after closing its playback vchan.
- The daemon also leaks one object for each successful cork request, so a qube that keeps sending UNCORK makes it use more and more dom0 memory.

## Cause and change (visible), commit 1

- When the playback vchan closes, the daemon drains the playback stream and frees it, but it still reads commands from the record vchan until its connection to the audio server is closed. A CORK or UNCORK in between passes a NULL stream to `pa_stream_is_corked()` or `pa_stream_cork()`, and libpulse aborts.
- The change skips the libpulse call while there is no playback stream and keeps storing the requested state in `u->play_corked`, as for a stream that isn't connected yet. This is the same kind of check that c6ce403 added for the record stream.

## Cause and change (visible), commit 2

- `pa_stream_cork()` returns a `pa_operation` that holds a reference for the caller, and the daemon never drops it, so each successful call leaks one operation.
- The change drops it right away through a small helper used at the six existing call sites, as the file's `pa_stream_drain()` callers already do. The helper checks for NULL because `pa_stream_cork()` returns NULL for a stream that isn't ready, and `pa_operation_unref()` doesn't accept NULL.

## Verification (Testing fold)

- Where: Qubes OS 4.3.2 on real hardware, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, PipeWire 1.2.8, pulseaudio-libs 17.0, KSM off (it matters for the memory numbers). dom0 RPMs built from `main` 4d8c2519, from this branch (tree ef5f0f0a, the same tree as the pushed commits), then `main` again; the stock 4.3.20 set restored at the end, `rpm -V` clean.
- How: a test program in a throwaway qube served the two audio vchans in place of the qube's agent; the daemon ran in dom0 with the arguments `qvm-start-daemon` uses.
- Before (`main`): the qube closes its playback vchan, then sends only CORK: `Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.`, exit 134, core dump. Only UNCORK: `Assertion 's' failed at ../src/pulse/stream.c:2312, function pa_stream_cork(). Aborting.`, exit 134, core dump. `main` again: the same.
- After: no abort and no core dump in either case; the daemon logs the commands and goes on.
- Memory: RSS of the daemon before and after 5 rounds of 100,000 UNCORK: `main` 11,180 kB to 60,860 kB; this branch 14,840 kB to 14,840 kB; `main` again 14,724 kB to 64,812 kB.
- Normal use, in a fresh qube with its own PipeWire agent: two playbacks, a 5 s recording with the microphone attached (589,824 bytes recorded, 327,724 of them the injected test signal), and playback again after restarting the qube's audio agent, all with this branch; same on `main`.
- Build: every commit builds with the Makefile's `-Werror`, 0 compiler warnings.
- Not tested: a separate audio qube (sys-audio), and a restart of dom0's audio server, where other uses of a NULL stream remain.
- Limit: the daemon still logs each command of a flood; this change doesn't address that.
- Proof: PROOF_URL.

## Decisive lines (trace folds)

Abort case, `main` (the qube closes its playback vchan, then sends CORK):
```
   pacat-simple-vchan exit status 134
     Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.
     Aborted (core dumped)
```
Same case, this branch:
```
   pacat-simple-vchan exit status 1
     1797342955.119841 Stream already corked
     1797342955.122492 vchan_is_eof
   core dumps since the case started: 0
```
(Exit status 1 comes after the test program that served the vchans had gone; every run in which that program exits ends this way.)

Flood, RSS 3.5 s after each round of 100,000 UNCORK:
```
main:        before 11180 kB, round 5 60860 kB
this branch: before 14840 kB, round 5 14840 kB
main again:  before 14724 kB, round 5 64812 kB
```

Normal use, this branch:
```
   playback 1: paplay exit 124 (124 = played until the 3 s timeout)
   microphone: recorded 589824 bytes, 327724 of them the 0x11 test signal
   playback after restarting the qube audio agent: paplay exit 124
   pacat-simple-vchan pid 1031675 still running: yes; core dumps: 0
```

## References

- None. (The old body's "Related to QubesOS/qubes-issues#11330" was wrong: that issue is about `-p` parsing in qubes-guid.)
