BLOCKING: none

NON-BLOCKING:
- The smallest fix for both reported symptoms is to skip playback calls without a stream and release each returned cork operation. | Keep both commits. Neither changes command ordering.
- `pulse/pacat-simple-vchan.c:445` owns command handling. `stream_drain_complete()` clears the playback stream at line 186. CORK checks it at line 494; UNCORK checks it at line 516 after clearing the requested state. | Keep both checks. They protect different calls and preserve the existing state transitions.
- `pulse/pacat-simple-vchan.c:163–168` owns operation cleanup. Its six callers are in `playback_stream_drain_cb()` at line 344, `vchan_rec_callback()` at lines 476, 489 and 517, and `stream_state_callback()` at lines 581 and 587. | Keep all six. Removing any conversion leaves that caller leaking its operation.
- Searched for `pa_stream_cork`, `pa_operation_unref`, `play_corked`, `pending_play_cork` and test fixtures. `start_drain()` and `playback_stream_drain()` release their operations at lines 210 and 297. Neither provides reusable cork handling. | Keep the shared helper and its NULL result check. The existing `test_mic.py` fixture covers Python microphone management, not these C callbacks.
- `pulse/pacat-simple-vchan.c:497` now logs “Stream already corked” even when no playback stream exists. | The diagnostic is imprecise, but deleting it would also remove the existing diagnostic for a connected, corked stream. Leave it unchanged in this removal-only review.
- No tests were added or modified, so none exercise only a guard. The new short-circuit condition and UNCORK guard leave connected-stream behavior, recording permissions, QubesDB writes and defaults unchanged. | Delete no hunks, branches or tests. This was a source review; I did not rerun the live tests.

CHOICE: n/a

VERDICT: ship
