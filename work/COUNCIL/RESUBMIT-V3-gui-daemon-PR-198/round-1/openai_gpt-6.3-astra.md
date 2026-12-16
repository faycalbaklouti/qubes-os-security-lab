BLOCKING: none

NON-BLOCKING:
- Smallest fix | Make vchan I/O nonblocking and resume partial record writes from the existing callbacks so the main loop can process microphone detach. Both channels share that loop, so retain both mode changes at `pulse/pacat-simple-vchan.c:1104,1132`.
- State ownership | `send_rec_data()` owns the fragment position stored in `pulse/pacat-simple-vchan.h:26`. In `pulse/pacat-simple-vchan.c`, lines 376–377 account for prior progress, 379–394 apply the existing discard policy, 396–407 advance on writes or yield when full, and 408–409 finish the fragment. Line 684 resets the position for a new stream. Those resets serve different lifetimes.
- Existing helpers | Searched both supplied source files for `rec_buffer_index`, `send_rec_data`, stream peek/drop, vchan reads, writes, space checks and callback registrations. The existing callbacks at lines 420 and 520 share one sender. The existing QubesDB watch at lines 941–976 owns permission changes. No second queue, permission check or retry scheduler is needed.
- Deletions and tests | Delete no hunk or branch. The outer loop at line 368 drains queued fragments after a stall; the inner loop at line 396 handles partial writes within one fragment. No tests changed or merely exercise a guard. The repository guide identifies `qubesguidaemon/tests/test_mic.py` as a QubesDB mock fixture, not a C audio transport test.
- Public behavior | The default remains `-b`, and `-n` retains its discard policy. With `-b`, a prolonged stall can now leave old audio queued and lose new audio once the stream queue fills. The help text at line 1162 still says “always block on vchan I/O,” although waiting now happens in the main loop. Playback and command reads that return short take the existing error paths. No new limit, option or test expectation was introduced.

CHOICE: n/a
VERDICT: ship
