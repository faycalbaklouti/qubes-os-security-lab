BLOCKING: none

NON-BLOCKING:
- Smallest fix | Make vchan I/O non-blocking and resume incomplete recording writes through the existing callbacks so the main loop can process microphone detach. The diff does only that, including the sibling playback read that could block the same loop.
- State ownership | `send_rec_data()` owns the fragment offset declared in `pulse/pacat-simple-vchan.h:26`. In `pulse/pacat-simple-vchan.c`, lines 368–377 select the fragment and calculate the remainder, 379–393 apply the existing discard policy, 396–406 advance or suspend the write, and 408–409 finish the fragment. Line 684 resets the offset for a new stream. These resets cover distinct lifetimes.
- Existing helpers | I searched the supplied source for `send_rec_data`, `rec_buffer_index`, `pa_stream_peek`, `pa_stream_drop`, `libvchan_buffer_space`, and the vchan callbacks. Lines 420 and 520 already dispatch recording work. Lines 1104 and 1132 configure separate channels. No duplicate scheduler or buffer is introduced.
- Removals and tests | Delete no hunks or branches. The inner loop handles partial writes and skips completely discarded fragments. The outer loop drains queued fragments. No tests were added or changed, so none exercise only a guard. The repository’s `test_mic.py` covers QubesDB microphone management, not C audio transfers.
- Public behavior | The early return becomes a loop at line 368. Both channel initializers switch from `true` to `false`. The `-b` default and `-n` discard policy remain, but `-b` now waits through the recording queue, whose capacity limits how much audio survives a stall. The unchanged help at line 1162 describes blocking literally.
- Verification scope | The supplied C file matches the patch’s `c01a7d3` blob, and reversing its hunks reproduces `c1b8351`. The plan names a different commit from the patch header. I verified the source comparison, not the live test results or the complete Git tree.

CHOICE: n/a

VERDICT: ship
