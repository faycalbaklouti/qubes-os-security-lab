# QubesOS/qubes-gui-daemon#198: decision

Decision: rewrite the PR, with the revision the earlier rework already built and proved (commit `a6e4c06bc8b6`, tree `8d6de2cc2808`). Written by Claude Opus 5.5 on 16 Dec 2026, as this lane's writer. I re-read the revision as its code author and would write the same code, so I keep it unchanged. That keeps its proof runs and its shape-reviewed tree valid.

## State read on 16 Dec 2026, 00:50 UTC

- Open, one commit `be749abed847` (Gemini 4 Carbon's code of 11 Dec), base `main`. `main` is still `4d8c2519ec70` (git ls-remote), the base of the revision.
- One comment, by Demi Marie Obenour on 14 Dec 16:46 UTC: "That actually might fix some other audio-related issues.  pacat-simple-vchan certainly should not block." It asks for nothing, so no reply is owed. Asked for: nothing. Not asked for: everything else. It supports the direction of the revision (no vchan call in pacat-simple-vchan waits for the qube).
- No review, no inline comment. QubesOS/qubes-issues#11368 has no comment (anonymous API, 16 Dec).
- Title `pulse: disconnect mic stream on detach when vchan stalls [sec:mid]` (priority re-judged on 15 Dec, done item PRIORITY-REJUDGE-20261215).
- The earlier rework is held only because it predates the 15 Dec standards (held/RESUBMIT-CODE-gui-daemon-198.md). Its code matches the current branch base, so its decision, proof runs and council record stay usable.

## Why the PR head doesn't stay

The earlier DECISION.md (lane RESUBMIT-CODE-gui-daemon) gives the full list. In short:

- It changes far more than the bug: a 512 KiB cap that drops audio under `-b`, `-ENOENT` handling, cork and flush before disconnect, connect/disconnect repairs and playback-path changes (C0.1, C3.3).
- One check in five places: `check_control_socket()` is called 5 times on the head and 0 times on `main` (C3.7).
- `git diff --shortstat origin/main`: head 2 files, 178 insertions, 38 deletions.

## Owner note (C1.2)

1. Owner: `send_rec_data()` in `pulse/pacat-simple-vchan.c`, the one place that writes recorded audio to the record vchan. With the vchan opened in blocking mode, it is where the main loop stops while the qube doesn't read, so the QubesDB watch (`control_socket_callback()`) never runs.
2. Existing helpers used: libvchan's non-blocking mode (`libvchan_client_init_async_finish(ctrl, false)`), which writes what fits and asks the peer for an event when it reads; `vchan_rec_callback()`, which already calls `send_rec_data()` on that event; the stream's own queue (`pa_stream_peek()` / `pa_stream_drop()`).
3. Sibling entry points: the `-n` path of the same function already checks the space first; the playback side reads only what `libvchan_data_ready()` reports, but a blocking read still waits if the qube takes back data it announced, so the playback vchan is opened non-blocking too (one line where it is created).
4. Places the revision changes: `send_rec_data()`; the two `libvchan_client_init_async_finish()` calls; one field in `struct userdata` for the position inside a partly written fragment, reset where the record stream is created.

## Read in full on the revision (C after the last edit)

- `send_rec_data()`: the loop writes what fits, keeps its position when the vchan is full and returns; `-n` discards from the current position, as before. A hole (`pa_stream_peek()` without data) returns without a drop, as on `main`.
- `vchan_rec_callback()`: commands are read only when 4 bytes are ready, so a non-blocking read returns them whole for a qube that keeps to the protocol. A qube that takes back announced data now ends its own pacat instead of stalling it.
- `process_playback_data()`: reads only what `libvchan_data_ready()` reported; a zero or short read already ends pacat. No change for a qube that keeps to the protocol.
- `connect_disconnect_rec_stream_locked()`: the position is reset next to `assert(!u->rec_stream)`.
- `vchan_play_async_connect()`, `vchan_rec_async_connect()`: only the blocking flag and a one-line comment each.

## Duplication counts (C3.7)

| Expression in `pulse/pacat-simple-vchan.c` | `main` | PR head | revision |
|---|---|---|---|
| `check_control_socket(` (declaration, definition, calls) | 0 | 7 | 0 |
| `libvchan_write(` | 1 | 3 | 1 |
| `pa_stream_drop(` | 1 | 6 | 1 |
| `libvchan_client_init_async_finish(` | 2 | 2 | 2 |

`rec_buffer_index` moves from a local variable to a field of `struct userdata`; it is not copied.

## 15 Dec standards

- Tests in their own commits: the revision adds no test. The repository has no C test harness (guide: C changes are checked by building with `-Werror` and a live run), so it stays one commit.
- Every commit builds and passes on its own: `make all BACKEND_VMM=xen` exit 0, 12 compiler calls with `-Werror`, 0 warnings; black 4 files unchanged; microphone tests 9 of 9, on `main` and on `a6e4c06` (this lane, `work/logs/ci-checks.txt`, `work/logs/lint-tests.txt`).
- No new end-to-end run: the tree is the one the published proof tested (`8d6de2cc`, proof at tracker `a1ef3c18`).
- The last code review is a removal-only shape round in this lane on tree `8d6de2cc2808` (council item RESUBMIT-V3-gui-daemon-PR-198).

## Left as it is, on purpose

- The `-b` help line still says "always block on vchan I/O". `-b` still selects waiting for the qube over discarding, so the option keeps its meaning; the wording is the maintainers' call, and the body can say so in one clause.
- The recording stream's `maxlength` (4 MiB in the PipeWire setup tested, about 24 s): after a long stall the qube first gets that queued audio. This is the one behaviour change beyond the bug, and the commit message and body state it.
- Flooding the main loop with vchan events, the connect/disconnect race and holes in the record stream: present on `main`, tracker notes of the earlier lane.

## Size

`git diff --shortstat origin/main`: PR head 2 files, 178 insertions, 38 deletions; revision 2 files, 41 insertions, 33 deletions (with `-w` 18 and 10). More than 30 changed lines only because the body of `send_rec_data()` is indented one level under the new loop.
