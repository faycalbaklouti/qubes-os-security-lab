# Plan: QubesOS/qubes-gui-daemon#198, revision of the code

Plan by Claude Fable 5.2 (round 1); revised after the round-1 council by Claude Opus 5.5 (refusal fallback), which also writes the code. Base: `main` `4d8c2519ec70`. Issue: QubesOS/qubes-issues#11368. No review or comment on the PR so far.

## Problem

A qube that stops reading microphone audio can receive sound recorded after the user detaches the microphone. While the qube does not read its record vchan, `pacat-simple-vchan` waits inside `libvchan_write()`, so it does not see the QubesDB change from `qvm-device mic detach`; the capture stream stays connected, and `pacat-simple-vchan` delivers the audio recorded after the detach once the qube reads again.

`pacat-simple-vchan` always finishes both vchans in blocking mode; `-b`, the default, only makes `send_rec_data()` wait for space instead of discarding.

## Options

A. The code on the PR (178 insertions, 38 deletions): both vchans non-blocking, a partial-write state machine with frame alignment and a 512 KiB cap, the QubesDB watch checked in five places, cork and flush before disconnect, connect/disconnect repairs and playback changes.

B. Stop waiting in `send_rec_data()` and change nothing else:
  1. Finish the record vchan in non-blocking mode (`libvchan_client_init_async_finish(u->rec_ctrl, false)`).
  2. `send_rec_data()` loops over the queued fragments with one write per fragment. A new field `rec_buffer_index` in `struct userdata` (`pulse/pacat-simple-vchan.h`) holds how much of the peeked fragment is already written, and is applied right after the peek, so `-b` and `-n` share one remaining-length calculation. Bytes that `-n` discards advance it. When a write is shorter than the remaining bytes (zero included), keep the position and return: libxenvchan has asked the qube to signal when it reads, and `vchan_rec_callback()` already calls `send_rec_data()` on that event. When a fragment is complete, reset the position and drop it.
  3. Reset the position where the record stream is created; that also covers pacat's `goto main`.
  The function body is re-indented under the loop.

C. Keep the blocking write and check the QubesDB watch before each fragment, about 10 lines.

## Trade-offs

A checks the watch in five places and changes paths the report does not need. It also makes `-b` drop audio beyond 512 KiB.

B keeps `pacat-simple-vchan` in its main loop: it handles the detach and disconnects the stream while the qube still stalls. `-b` keeps not discarding while the stream's queue has room, and libpulse bounds that queue by the stream's `maxlength` (recorded in the run). `-n` keeps its overrun policy. 9795a4e made blocking the default because "the PipeWire agent will usually be able to free up space in the capture vchan quickly enough to avoid an overrun"; B keeps that. The loop lets a backlog drain at the qube's read speed after a stall; without it, a backlog would stay in the queue and keep the delay up. A's 4-byte alignment is not carried over: a qube that reads odd sizes only garbles its own stream. Holes keep `main`'s handling (tracker note).

Left open: a qube that floods vchan events or commands may keep the main loop away from the QubesDB watch. That is present on `main`, not caused by this change and not shown live; it becomes a tracker item, and the PR text names it in one clause.

C still waits inside `libvchan_write()` for as long as the qube does not read, so a detach during the stall is seen only when the qube reads, which is the reported bug.

`--help` keeps its wording ("always block on vchan I/O"): `-b` still selects waiting for the qube over discarding.

## What the maintainers would prefer: B

- 9795a4e (Demi Marie Obenour, QubesOS/qubes-issues#8887): the default exists to avoid overruns; B keeps that and A does not.
- Marek's fixes on this path change the function that owns the state: 11698c7 (11 insertions, 2 deletions), 97c9e36 (24 insertions, 4 deletions).
- PR #177 uses the existing stream state and callbacks; B does the same with `vchan_rec_callback()`.

## Tests

CI: `make all BACKEND_VMM=xen` (`-Werror`) in a Fedora 41 container, `black -l80 --check --diff qubesguidaemon`, and the microphone unit tests, on `main` and on the branch; a build with our #200 applied on top. Then RPMs from `rpm_spec/gui-daemon.spec.in`, installed on a KSM-free bare-metal Qubes OS 4.3.2 dom0 with PipeWire under its lock, reverted with `rpm -V` clean; versions and repository recorded. A test program in a throwaway qube takes the place of the audio agent. dom0 feeds a counter pattern into the capture source.

| Build | stall, detach: `/audio-input/<qube>` while stalled | stall, detach, marker, reattach, read: marker bytes received |
|---|---|---|
| `main` | stays `1` until the qube reads | > 0 |
| B | `0`, stream terminated, within N ms of the detach | 0 |
| `main` again | as the first row | as the first row |

Must keep working, on `main` and on B: the qube's real PipeWire agent records and plays; after a 3 s stall the reader gets the queued audio in order without a gap and the delay returns to its earlier value; a slow reader (64 bytes per 100 ms) gets every byte in order; `-n` with a full ring discards as on `main`; a stall longer than `maxlength` keeps pacat's RSS bounded and its CPU time near zero; PipeWire restart and test-program restart while recording; detach, attach, record stop and start with the normal agent; SIGSTOP on the qube's audio daemon with `qubesdb-read` in dom0; `qubes.tests.integ.audio` where the host can run it.

## Decision

Option B as written above. Only `pulse/pacat-simple-vchan.c` and `.h` change; one `pulse:` commit replaces be749abed847 by force-push.

## After council round 2 (Claude Opus 5.5) and the resume (Claude Fable 5.2)

Round 2 kept option B and changed two things in the code: the inner write loop of `main` stays, so a fragment that `-n` discards completely is not written with length 0, and an assert guards the offset before it is subtracted. The commit message no longer says that `-b` never discards: the audio waits in the stream's queue, up to its `maxlength`.

New evidence for B over C: Demi Marie Obenour, who made blocking the default in 9795a4e, commented on the PR on 14 Dec: "pacat-simple-vchan certainly should not block." (https://github.com/QubesOS/qubes-gui-daemon/pull/198#issuecomment-7706639237). C would keep the blocking write.

Claude Fable 5.2 derived the change again from `main` after the resume and keeps commit c96106f unchanged (tree c23ff9c6bc2cf1fb6fd1b8f330e6df01071ccf91).

## After council round 3 (code and message by Claude Fable 5.2, this record by Claude Opus 5.5)

Only the Claude Fable 5.2 critic finished before the run was stopped (round-3 SUMMARY.md). Its two blocking points changed the commit:

- The playback vchan was still finished in blocking mode, and a qube can make a blocking read wait by taking back data it announced. It is now finished in non-blocking mode too, one line where it is created (`vchan_play_async_connect()`); `process_playback_data()` already ends on a short or zero read. Same flaw at the sibling call site (C1.4), so it belongs in this commit.
- The commit message claimed the delay goes back to normal after a stall. It now says the queue empties as fast as the qube reads and that after a long stall the qube first gets up to `maxlength` (4 MiB, about 24 s) of old audio.

Measured on the new tree (bare-metal dom0, 20:51-21:17 UTC): the issue's slow reader, the real agent stopped while it records, and a 30 s stall with the real agent (no lasting delay on either build). Choice unchanged: option B plus the playback flag, commit 7395373bc165, tree 8d6de2cc280870e02e35d5451f28c1c491e15bbf, 41 insertions and 33 deletions (`-w`: 18 and 10).
