1. Open the record vchan in non-blocking mode, keep the partially written peeked-fragment offset across callbacks in `struct userdata` (reset when creating a recording stream), and loop in `send_rec_data()` until PulseAudio's queue empties or `libvchan_write()` returns zero; the diff does that plus flipping the sibling playback vchan to non-blocking mode in `vchan_play_async_connect()` (`pulse/pacat-simple-vchan.c:1103-1104`), which closes the same blocking-vchan-in-main-loop flaw on the playback read path in one code line without adding any branch.

2. Two pieces of state are touched, each with a single owner:
- Peeked-fragment write progress (`u->rec_buffer_index`, declared at `pulse/pacat-simple-vchan.h:26`): owned during streaming by `send_rec_data()`, which applies the offset once after `pa_stream_peek()` (`pulse/pacat-simple-vchan.c:376-377`), advances it for `-n` overrun discard (`pulse/pacat-simple-vchan.c:391`) and completed `libvchan_write()` bytes (`pulse/pacat-simple-vchan.c:406`), passes it to `libvchan_write()` (`pulse/pacat-simple-vchan.c:397`), and clears it on `pa_stream_drop()` (`pulse/pacat-simple-vchan.c:408`). Stream-lifecycle initialization is owned once by `connect_disconnect_rec_stream_locked()` (`pulse/pacat-simple-vchan.c:684`), the sole site that creates `u->rec_stream`, covering detach/reattach, PulseAudio reconnect, and `goto main` reconnect without duplicating resets across teardown paths.
- Vchan blocking mode: owned once per vchan at its async-connect completion call in `vchan_play_async_connect()` (`pulse/pacat-simple-vchan.c:1104`) and `vchan_rec_async_connect()` (`pulse/pacat-simple-vchan.c:1132`). No second place computes, filters, schedules, or toggles either state.

3. Searched `pulse/` (`pacat-simple-vchan.c`, `pacat-simple-vchan.h`, `qubes-vchan-sink.h`, `Makefile`, `config.h`, `qubes-default.pa`), `gui-common/` (`txrx-vchan.c`, `double-buffer.c`), `include/` (`txrx.h`, `double-buffer.h`, `util.h`), `qubesguidaemon/tests/test_mic.py`, and all `libvchan_` call sites across the repository, plus `libvchan` (`vchan/libvchan.h`, `vchan/init.c`, `vchan/io.c`), Xen's `libxenvchan` (`xen/io.c`), and `/usr/include/pulse/stream.h`. Existing pieces reused by the diff:
- `vchan_rec_callback()` (`pulse/pacat-simple-vchan.c:442-521`), already watching `libvchan_fd_for_select(u->rec_ctrl)` and calling `send_rec_data(u->rec_stream, u, false)` at line 520.
- `libvchan_client_init_async_finish()`'s existing `blocking` parameter (`vchan/libvchan.h`), avoiding any `libvchan_set_blocking()` call.
- Libpulse's client-side `record_memblockq` via `pa_stream_peek()` / `pa_stream_drop()` / `pa_stream_readable_size()`, avoiding a custom buffer or `gui-common/double-buffer.c` (which uses process-global state, calls `xmessage`/`exit(1)`, and is not linked by `pulse/Makefile`).
- `process_playback_data()` (`pulse/pacat-simple-vchan.c:208-272`), which already handles `l < 0`, `l == 0`, and short reads from `libvchan_read(u->play_ctrl, ...)` without new code.
- `connect_disconnect_rec_stream_locked()` (`pulse/pacat-simple-vchan.c:665-722`) as the single stream-creation site.
- Test fixtures: `qubesguidaemon/tests/test_mic.py` only unit-tests the Python `qubesd` microphone extension; the repository has no C test harness (`qubes-gui-daemon.md` section 3).

4. None. Excluding re-indentation of the `send_rec_data()` body inside the `while` loop, the patch is 18 insertions and 10 deletions (including four one-line comments):
- The `while (pa_stream_readable_size(s) > 0)` loop (`pulse/pacat-simple-vchan.c:368-410`) cannot be removed because sending only one fragment per callback would leave backlogged fragments undrained and would fail to arm `VCHAN_NOTIFY_READ` inside `libxenvchan`'s `fast_get_buffer_space()` whenever a single fragment fits in the ring.
- Keeping the existing inner `while (rec_buffer_length > 0)` loop (`pulse/pacat-simple-vchan.c:396-407`) prevents calling `libvchan_write()` with length zero after a full-fragment discard in `-n` mode.
- The single new conditional branch (`if (l == 0) return;` at `pulse/pacat-simple-vchan.c:403-404`) is the non-blocking full-vchan exit; `assert(u->rec_buffer_index < rec_buffer_length)` (`pulse/pacat-simple-vchan.c:376`) guards against `size_t` underflow on the next line and matches the file's existing `assert()` idiom.
- `vchan_play_async_connect()` (`pulse/pacat-simple-vchan.c:1103-1104`) is one code line fixing the sibling blocking-vchan site (`qubes-code-quality` C1.4, and consistent with Demi Marie Obenour's PR #198 comment that `pacat-simple-vchan` should not block).
- No tests are added in the diff, so no tests exercise a guard instead of a behaviour.

5. Beyond preventing the record-vchan mic-detach stall:
- `vchan_play_async_connect()` (`pulse/pacat-simple-vchan.c:1104`) opens `u->play_ctrl` non-blocking: unchanged for a protocol-compliant qube because `process_playback_data()` and `quit:` only read up to `libvchan_data_ready(u->play_ctrl)` (clamped by `pa_stream_begin_write()`), whereas a malicious qube retracting announced ring data now hits the existing `l == 0` reconnect or short-read exit path instead of stalling the main loop.
- Under default `-b` mode, `send_rec_data()` queues audio in PulseAudio's stream buffer up to `maxlength` instead of blocking `libvchan_write()`; once `maxlength` fills during a long stall, new audio is dropped by PulseAudio/PipeWire while older queued audio stays at the front of the queue.
- Under `-n` mode, `send_rec_data()` now drains all queued fragments per call (`while (pa_stream_readable_size(s) > 0)`) instead of one fragment per callback (discarding any overflowed subsequent fragments in the same `stream_read_callback()`, while `vchan_rec_callback()` still stops without discarding when a fragment exceeds `vchan_buffer_space`), and tracks partial writes/discards via `u->rec_buffer_index` if `libvchan_write()` returns zero after `libvchan_buffer_space()` reported space.
- Defaults (`u.never_block = false`), CLI options, `usage()` wording (`pulse/pacat-simple-vchan.c:1161-1162`), and existing tests (`qubesguidaemon/tests/test_mic.py`) are unchanged.

BLOCKING: none

NON-BLOCKING: none

CHOICE: n/a

VERDICT: ship
