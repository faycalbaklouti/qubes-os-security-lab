# QubesOS/qubes-gui-daemon#200: rewrite

Decision: rewrite to two small commits, the abort fix and the leak fix. The coalescing of commands goes.

## The PR as it is (head 91b48a02, tree 754a9b9e)

`git diff --shortstat origin/main...pr200`: 1 file changed, 65 insertions(+), 45 deletions(-).
Nobody has commented on or reviewed it (GitHub snapshot of 2026-12-15T11:00:23Z).
The code and commit message were written by Claude Opus 5.5 (RESUBMIT-ATTRIB).

It does three things in one commit:

1. It skips CORK and UNCORK while `u->play_stream` is NULL (libpulse aborts in `pa_stream_is_corked()` or `pa_stream_cork()` otherwise).
2. It drops the `pa_operation` reference returned by every `pa_stream_cork()`, through a `stream_cork()` helper.
3. It reads all queued commands first and acts once per batch on the final state. That restructures the whole command switch, moves the QubesDB write and every cork call out of it, and changes the order in which mixed commands take effect.

`style-check --kind shape`: WARN size (110 changed lines), WARN same-stmt (3).

## Why rewrite

- Item 3 is a behaviour change beyond the bug (C3.3). It only reduces the per-command cost of a flood: each qube has its own `pacat-simple-vchan`, and a qube that floods its own audio daemon only slows that daemon down. It is most of the diff.
- Items 1 and 2 are two separate problems (C1.6), so they become two commits in the one PR, as marmarek keeps related changes in separate commits (QubesOS/qubes-gui-daemon#187).
- Item 1 at the use site is how the maintainers fixed the same assertion for the record stream: c6ce403 "Prevent PulseAudio assertion failure" added `u->rec_stream &&` to the condition before `pa_stream_is_corked()`.
- Item 2 needs a helper: `pa_stream_cork()` returns NULL for a stream that isn't ready, and `pa_operation_unref(NULL)` asserts, so each of the 6 call sites would otherwise need three lines. The file already drops the reference of its drain operations (`start_drain()`, `playback_stream_drain()`).
- `play_stream` is NULL in two windows on `main`: after the final drain on playback vchan EOF (`stream_drain_complete()`), and while `pulseaudio_reconnect()` waits for the audio server, because the record vchan's handler stays registered. The guard covers the cork commands in both, but the reconnect window has other NULL uses (playback data, the record stream), so the commit message claims only the first window, which the bare-metal run shows. Keeping `play_corked` lets the existing READY handler restore the requested state.
- The body's "Related to QubesOS/qubes-issues#11330" is wrong: that issue is about `parse_cmdline_prop()`, not audio. It goes.

## Should it exist (C0)

Found by code analysis; no user has reported it. By C0.2 it wouldn't be opened today. It is open and unreviewed, though, and after the rewrite it is a short review of a real abort and a real leak in a dom0 daemon that handles input from qubes. So I recommend the revision over withdrawing it; the judge can still choose to withdraw. No security claim is made; it stays `[bug:...]` with the priority the judge sets (`mid` today).

## Out of scope (tracker notes)

- The record stream has the same NULL window during a reconnect: with the microphone attached, `send_rec_data()` asserts on a NULL stream at the end of every record-vchan event, and START or STOP call `pa_stream_cork()` on it. Its owner is the record state machine, which #198's revision also changes.
- After a reconnect, the READY handler registers a second record-vchan watch without freeing the first.
- A qube can still make its daemon handle and log each of a flood of commands (one log line per UNCORK).
- `stream_drain_complete()` drops the operation returned by `pa_context_drain()` without releasing it: one per end of the playback vchan, growing with each reconnect of the qube's agent.

All of these are in `TRACKER-NOTES.md` (notes 2 to 5).

## Revision

Two commits, `pulse/pacat-simple-vchan.c` only: `1 file changed, 15 insertions(+), 7 deletions(-)` (before: 65+ 45-). Commits `1503dbbd`, `d36d6e2e`, tree `ef5f0f0a`. Verified on Qubes OS 4.3.2 on real hardware with RPMs built from `main`, the revision and `main` again (`proof-for-publish/QubesOS__qubes-gui-daemon__200-revision/`): no abort after the playback vchan closes, RSS flat over 500,000 UNCORK commands, playback, recording and an agent restart work with the qube's own PipeWire agent.
