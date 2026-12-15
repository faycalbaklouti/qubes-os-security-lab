1. Smallest change: finish the record vchan in non-blocking mode and have `send_rec_data()` keep its position in the peeked fragment, so a full vchan returns to the main loop instead of waiting in `libvchan_write()`. The diff does that plus one thing more: the playback vchan flag (`pulse/pacat-simple-vchan.c:1103-1104`). The outer loop (`:368`) is part of the fix, not extra: without it a backlog would drain one fragment per event and the delay would stay after a stall. Reviewed tree `8d6de2cc280870e02e35d5451f28c1c491e15bbf` (commit a6e4c06); the patch file has the same patch-id as the branch diff, and the input `.c` file is identical to the branch file.

2. Owner: `send_rec_data()` owns the write position in the peeked fragment. It lives in `struct userdata` (`pacat-simple-vchan.h:26`) because it must survive between calls, and its lifetime is the record stream's. Places in the diff, all in `pacat-simple-vchan.c`:
   - Remaining length: `:376-377`, once, shared by `-b` and `-n`.
   - Advance the position: `:391` (discarded bytes) and `:406` (written bytes). 2 places on base, 2 on head.
   - Reset the position: `:408` (fragment done) and `:684` (new stream). Base had one initialiser at the declaration. Both are needed, one per fragment and one per stream.
   - Overrun filter: `:386`, 1 on base, 1 on head.
   - Retry scheduling: nothing added. `:403-404` returns, and the existing `vchan_rec_callback()` (`:520`) and `stream_read_callback()` (`:420`) call back in.
   - Blocking mode: `:1104` and `:1132`, the same flag at the two sibling init sites, 2 on base, 2 on head.

   No second place computes, filters or schedules the same thing.

3. Existing helpers. I searched `git grep` for `libvchan_*`, `never_block`, `rec_buffer` and `async_finish` on `origin/main` and the branch, then `libvchan.h`, `vchan/io.c` and `vchan/init.c` in qubes-core-vchan-xen, then `libxenvchan_write/read/send` in Xen's `tools/libs/vchan/io.c`.
   - `libvchan_send()` (whole or nothing) can't replace the new field. The qube chooses the ring size (8192 in the PulseAudio agent, `buffer_size` in the PipeWire one), and a non-blocking send of a larger fragment returns 0 forever.
   - `libvchan_set_blocking()` exists, but `libvchan.h:74-76` says to prefer the `blocking` parameter after an async init, which the diff uses.
   - `libvchan_buffer_space()` is already used for `-n` and stays the only pre-check.
   - There is no C test harness in the repository; `qubesguidaemon/tests/test_mic.py` covers only the Python side.

4. I would delete no hunk or branch; the diff has no tests. The one guard is `assert(u->rec_buffer_index < rec_buffer_length)` at `:376`. It can't fire, because libpulse keeps the peeked chunk until `pa_stream_drop()` and `:684` resets the position per stream. I'd keep it: it sits before a `size_t` subtraction that feeds a write to the qube, and the file asserts its invariants the same way (`:351`, `:417`, `:683`).

5. Changes beyond the bug:
   - **Playback vchan:** a playback read no longer waits. For an agent that keeps to the protocol nothing changes, because `libxenvchan_read()` differs between the modes only when no data is ready. A qube that takes back announced data now gets `disconnected` and a reconnect (`:248-251`) instead of a hung daemon.
   - **Command read at `:459`:** it now fails with `Failed to read from vchan` and exit 1 if the qube takes back command bytes, instead of waiting. This follows from the record flag the fix needs.
   - **`-b`:** it no longer waits in the vchan; audio waits in the stream queue up to `maxlength` (4194304 in the issue's trace) and is lost beyond it. The commit message says so.
   - **`--help` (`:1161-1162`):** it still says "block" and "never block on vchan I/O", though neither mode waits now.
   - **`-n`:** one call now handles every queued fragment instead of one; the discard policy is the same.
   - No defaults, operators or existing tests change.

BLOCKING: none

NON-BLOCKING:
- Playback flag, `pulse/pacat-simple-vchan.c:1103-1104` and the commit message's fourth paragraph: not needed for the reported stall, and the plan lists no run that shows a playback read waiting. It is still the same flaw at the sibling call site, one line, and matches https://github.com/QubesOS/qubes-gui-daemon/pull/198#issuecomment-7706639237 ("pacat-simple-vchan certainly should not block"; DemiMarie, a contributor, who wrote 9795a4e). | Keep. If a maintainer asks for a test case or a split (as in https://github.com/QubesOS/qubes-core-admin/pull/810), drop this hunk and that paragraph.
- `--help` wording at `:1161-1162` no longer matches the code literally. | No change in this commit; expect the question.
- `style_check.py --kind shape` gives one WARN and no FAIL: 74 changed non-test lines. | The lane note needs its sentence: 28 lines with `-w` (18 insertions, 10 deletions); the rest is the re-indent under the loop that drains the backlog.
- `style_check.py --kind commit-msg` exits with 0 failures and 0 warnings, but its linguistic detectors were skipped here (no spacy). | The judge runs it once where spacy is installed before pushing.
- First sentence of the commit message ("or read it slowly"): the issue's bare-metal trace supports it, with 881,856 B of post-detach audio delivered to the slow reader on the stock build. | None.

CHOICE: n/a

VERDICT: ship
