# QubesOS/qubes-gui-daemon#197: decision

Decision: rewrite by removal. The fix stays byte-for-byte; the test harness goes. Written by Claude Opus 5.5 (this lane), 16 Dec 2026.

## The PR as it is

Head `aa2cd1409908dd4fc2906e67ff3aab35441396ef` (tree `84709b92`) on `main` `4d8c2519`, one commit, no comment, no review, no label (GitHub snapshot 2026-12-16T06:16:18Z). `git diff --shortstat`: 6 files changed, 525 insertions(+), 8 deletions(-). The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer. The code is by Claude Opus 5.5 (RESUBMIT-ATTRIB, DEEP-ATTRIB transcript match, session ses_dabe71675ffepHId8W2fymFh4e).

| File | Lines | Ships? |
|---|---|---|
| `gui-common/txrx-vchan.c` | +47 -7 | yes: the fix |
| `gui-daemon/Makefile` | +3 | yes: `-DBACKEND_VMM_<backend>` for the `#ifdef` in the fix |
| `gui-common/tests/test-txrx-vchan.c`, `gui-common/tests/libvchan.h` | +455 | no: a model of both vchan backends |
| `gui-common/Makefile`, `.gitignore` | +20 -1 | no: `make check` for the model |

## Owner

- Owner: `write_data()` in `gui-common/txrx-vchan.c` owns the double buffer flush, the only place that calls `libvchan_buffer_space()` for the daemon's sends (also reached from `wait_for_vchan_or_argfd_once()` through `write_data(vchan, NULL, 0)`).
- Helpers reused: `write_data_exact()` for the unbuffered path, `handle_vchan_error()`, the double buffer API; the `BACKEND_VMM_$(BACKEND_VMM)` define idiom of `shmoverride/Makefile`.
- Siblings: `pulse/pacat-simple-vchan.c` calls `libvchan_buffer_space()` on its own ring; not touched (separate program, separate tracker question).
- Places changed: `write_data()` and a new `write_data_nonblock()` (two backend variants), `gui-daemon/Makefile`.
- `libvchan_buffer_space(`: 1 call on base (`write_data()`), 1 on head (moved into the socket variant). `#ifdef BACKEND_VMM_`: 0 in gui-common on base, 1 on head.

## Why this shape

- A smaller fix does not remove the event. An early return for an empty buffer alone still calls `libvchan_buffer_space()` for every message, and that call is what asks the agent for the event.
- The socket backend has no `libvchan_set_blocking()`, so it needs its own variant; the build define is the one `shmoverride/Makefile` already uses.
- The harness goes. The repository has no C test harness (guide section 3: "C changes require building cleanly under `-Werror` and live dom0/GuiVM verification"); 455 test lines for 54 non-test lines fail the test-ratio check (above 120 test lines), and nobody asked for tests. A model of both vchan libraries is new machinery a maintainer would carry (C3.2). It stays on the proof page as supporting material.
- The shipped files are unchanged from the tested head: `git diff aa2cd140 HEAD -- gui-common/txrx-vchan.c gui-daemon/Makefile` is empty, and `qubes-guid` built from both trees in the same container has the same sha256 (`c50997b16adfaee1`). So the bare-metal run of 12 Dec (proofs/QubesOS__qubes-gui-daemon__197) holds for this commit; no new end-to-end run.
- Commit message rewritten: no test paragraph, no trailer, the closed-vchan behaviour change stated in one paragraph.

## Withdrawal considered

Lane RESUBMIT-CODE-gui-daemon-w2a chose to withdraw on 15 Dec (no user-visible gain, C0.4/C3.4), and its plan critics (GPT 6.3 Astra, Gemini 4 Neon) agreed; nothing was queued. I don't withdraw: the user decided on 16 Dec to bring every submitted PR to the current standard, and the orchestrator listed #197 for that after the w2a decision. The gain is measured and stated honestly (event-channel interrupts for 3000 pointer moves: about 3000 to 0; for 500 key presses 1060 to 113), the title keeps `[perf:low]` so the maintainer can defer it, and without the harness the review cost is one function. The orchestrator can still choose withdrawal; the w2a records hold its text plan.

## Size

`git diff --shortstat origin/main`: before 6 files changed, 525 insertions(+), 8 deletions(-); after 2 files changed, 50 insertions(+), 7 deletions(-). Commit `ef0757c34026d89e2b3308478505957ccd302612`, tree `d62ec930e44b7e8a951b69186d144d9adced5bf1`.
