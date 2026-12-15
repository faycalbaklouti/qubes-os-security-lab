# QubesOS/qubes-gui-daemon#198: decision

Decision: rewrite. The code on the PR goes well past the reported problem and repeats one check in several places.

## State of the PR, read on 14 Dec 2026 19:51 UTC

- Open, one commit `be749abed847` on `main` `4d8c2519ec70` (`main` has not moved).
- `git diff --shortstat` against the base: 2 files changed, 178 insertions(+), 38 deletions(-), all non-test code in `pulse/pacat-simple-vchan.c` and `.h`.
- No review and no inline comment. One comment, by Demi Marie Obenour on 14 Dec 2026 16:46 UTC: "That actually might fix some other audio-related issues.  pacat-simple-vchan certainly should not block." (https://github.com/QubesOS/qubes-gui-daemon/pull/198#issuecomment-7706639237). It asks for nothing and needs no reply. Asked for: nothing. Not asked for: any change. What it tells us: the author of `9795a4e`, the commit that made blocking the default, wants pacat-simple-vchan not to wait for the qube, which is what the revision keeps from the PR.
- The linked issue QubesOS/qubes-issues#11368 has no comment; a maintainer labelled it `P: default`, `needs diagnosis`, `pr submitted`, `C: audio`, `affects-4.3`. It has no `security` label, while our title carries `[sec:high]`: a point for the priority judge, not for the code.
- No judge-queue item, held item or other lane covers a revision of this PR. Our PR #200 (command floods on the same file) is a separate item and is not touched here; the revision builds with #200 applied on top.
- The commit author is `faycalbaklouti@users.noreply.github.com`, not the `133955468+` address every commit must carry (C5.3).

## Why the code does not stay

1. It fixes more than the problem. The reported problem is one blocking call: `send_rec_data()` waits inside `libvchan_write()` while the qube does not read. The patch also changes the playback read path, caps buffered audio at 512 KiB, treats a deleted QubesDB entry as "disabled", corks and flushes the stream before disconnecting, changes what `control_socket_callback()` does on a read error, and repairs the connect/disconnect state machine. None of these is needed for the detach to work when the qube stalls (C0.1, C3.3, C1.5).
2. One check at five call sites. `check_control_socket()` polls the QubesDB watch once from `process_playback_data()`, twice from `send_rec_data()` and twice from `vchan_rec_callback()` (CG2).
3. `send_rec_data()` grew from 52 to 113 lines, plus a 13-line helper, with two write branches that do the same partial-write bookkeeping, a second drop loop and three repeats of one condition (CG2).
4. New behaviour nobody asked for: with `-b` (the default) recorded audio beyond 512 KiB is now dropped, although `9795a4e` made blocking the default so that nothing is dropped (QubesOS/qubes-issues#8887).

## What the problem needs

Symptom: with the microphone attached, a qube stops reading its record vchan, or reads it slowly. `qvm-device mic detach` returns, but `pacat-simple-vchan` is blocked in `libvchan_write()` and does not see the QubesDB change. The capture stream stays connected, and audio recorded after the detach reaches the qube.

Owner: `send_rec_data()` is the one place that writes recorded audio to the vchan, and it is where the main loop gets stuck. Places this patch changes: `send_rec_data()`; the two lines that open the record and the playback vchan in blocking mode; one field in `struct userdata` for the position inside a partly written fragment, reset where the record stream is created.

Existing helpers used: libvchan's non-blocking mode (`libvchan_client_init_async_finish(ctrl, false)`), which writes what fits and asks the peer for an event when it reads; `vchan_rec_callback()`, which already calls `send_rec_data()` on that event; the stream's own queue (`pa_stream_peek()`/`pa_stream_drop()`), which libpulse bounds by `maxlength`.

Sibling handling: the `-n` path in the same function already checks the space first and never blocks. The `-b` path keeps its meaning for the data (nothing is discarded while the stream queue has room); only the waiting moves from `libvchan_write()` to the main loop. The playback side reads only what `libvchan_data_ready()` reports, but in blocking mode a read still waits when the qube takes back data it announced before the read (round-3 council; Xen 4.19.6 `tools/libs/vchan/io.c`). So the playback vchan is opened in non-blocking mode too, one line where it is created; `process_playback_data()` already ends on a zero or short read. With both, no vchan call in `pacat-simple-vchan` waits for the qube, which is what the only comment on the PR asks for.

Why the function gets a loop: with a write that can stop early, a backlog builds in the stream's queue while the qube stalls. `main` sends one fragment per callback, which would leave that backlog, and its delay, in place for good.

The smaller alternative, keeping the blocking write and checking the QubesDB watch before each fragment (about 10 lines), stops the audio but leaves `pacat-simple-vchan` blocked and `/audio-input/<qube>` at `1` for as long as the qube does not read. The comment above points the same way: pacat-simple-vchan should not block.

## Must keep working

- Recording with the qube's real audio agent: the qube records what dom0 captures, and playback still works.
- After the qube stops reading for a few seconds and reads again, it gets the queued audio in order; with the qube's own agent, a 30 s stall adds no lasting delay (measured on both builds, t198g.log).
- `-n` still discards what does not fit.
- Detach and attach with a normal agent, and record stop and start from the qube.
- PipeWire restart in dom0 and a restart of the qube's audio agent while recording.

## Left out, on purpose

- Starvation of the QubesDB watch by a qube that floods vchan events or commands. libpulse's glib main loop dispatches one I/O event per iteration, newest first, and the watch is the oldest. This is present on `main`, is not caused by this change and was not demonstrated live; CG4 (c) puts it in the tracker as its own item. Command floods are also the subject of our #200.
- The connect/disconnect race in `connect_disconnect_rec_stream_locked()` when the setting flips while a transition is in progress: present on `main`, its own tracker note.
- A hole in the record stream (`pa_stream_peek()` returning no data with a length) is never dropped: present on `main`, its own tracker note.
- The 512 KiB cap, the `-ENOENT` handling, cork and flush before disconnect, the PR's other changes to the playback path and the error handling in `control_socket_callback()`.
- The `--help` text of `-b` ("always block on vchan I/O"): `-b` still selects waiting for the qube over discarding.

## Size

`git diff --shortstat origin/main`: PR head 2 files changed, 178 insertions(+), 38 deletions(-); revision after council round 3 (commit 7395373) 2 files changed, 41 insertions(+), 33 deletions(-), and with `-w` 18 insertions(+), 10 deletions(-); before round 3 (c96106f) 39 insertions, 32 deletions. The 2 lines of growth are the playback flag and its comment (round-3 blocking point 1). More than 30 changed lines (C3.1) only because the body of `send_rec_data()` is indented one level under the new loop. Final commit a6e4c06bc8b6729fb67995ae375f6339980ff54b has the same tree as 7395373 (round-4 wording of the message only); the shape round (council round 5) on that tree: ship from GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, no removal.

## Who wrote what

The code on the PR today was written on 11 Dec by Gemini 4 Carbon (attribution record `RESUBMIT-ATTRIB/attribution.json`, entry for this PR), which the rule of 14 Dec no longer allows for submitted code. In this lane Claude Fable 5.2 wrote the decision and the round-1 plan. Fable 5.2 then became unavailable (out of credit at 15:03 and 16:07 UTC, and its retry route declined the turn at 16:08 UTC), so the refusal fallback, Claude Opus 5.5, wrote the plan revision, the code of the revision (commit c96106f, tree c23ff9c6bc2cf1fb6fd1b8f330e6df01071ccf91) and its commit message, and ran it in the lab. After the lane resumed at 19:17 UTC, Claude Fable 5.2 derived the change again from `main`, read every touched function in full, and found nothing it would write differently in the record path. After council round 3, Claude Fable 5.2 opened the playback vchan in non-blocking mode (one line and its comment), shortened two comment lines and wrote the commit message again: commit 7395373bc1655989d3b62639c4925ae3727b6734, tree 8d6de2cc280870e02e35d5451f28c1c491e15bbf. Claude Opus 5.5 updated this file after round 3 as refusal fallback (21:22 UTC); it changed no code. Claude Fable 5.2 wrote the round-4 wording of the commit message (commit a6e4c06, same tree, 21:52 UTC). A Gemini model wrote only internal notes during the 15:04-15:10 UTC availability fallback (notes/gemini-internal/); nothing submitted comes from them.
