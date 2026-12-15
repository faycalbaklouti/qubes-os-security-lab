# Title
`qubes-compositor: fix clipboard paste and popup focus aborts, dump-ack leak, and unit typo [bug:low]`

# Target
- Repository: `QubesOS/qubes-gui-agent-wayland` (base branch `for-review`, tested on `f1d8c106146e`; orthogonal to open PR `#1`)
- Patch: `/srv/qubes-lab/runs/completion-20261212/EXP-U10-ver/patches/f03-f04-qubes-gui-agent-wayland-combined.patch`
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1d43207f7e7cd6f4aea719b090b2accb237d05f7/proofs/QubesOS__qubes-gui-agent-wayland__clipboard-popup-dump-ack/README.md

# PR Body

Fixes five bugs in `qubes-gui-agent-wayland` (`qubes-compositor`) found during audit of `for-review` (`f1d8c10`):

- Pasting an empty (`untrusted_len == 0`) `MSG_CLIPBOARD_DATA` payload calls `write(fd, ..., 0)` and aborts on `assert(res > 0)` in `qubes_data_writer_write_data()`. `qubes_data_source_send()` now closes `fd` directly when `size == 0` and guards zero-length writes.
- `qubes_data_source_send()` writes synchronously to the client-supplied paste `fd` without `O_NONBLOCK`, stalling the compositor event loop if the pipe is full. It now sets `O_NONBLOCK` on `fd`.
- `handle_focus()` on `XCB_FOCUS_OUT` destroys an `xdg_popup` and immediately asserts `seat->keyboard_state.focused_surface == NULL` before calling `wlr_seat_keyboard_notify_clear_focus(seat)`, aborting because `wlroots 0.16` clears keyboard focus on `wlr_surface` destroy rather than `wlr_xdg_popup` destroy. The assertion now runs after `wlr_seat_keyboard_notify_clear_focus(seat)`.
- When a window closes before its `MSG_WINDOW_DUMP_ACK` arrives (or when the GUI daemon reconnects), `src/qubes.rs` and `qubes_parse_event()` drop the ACK for the null/missing view without popping `server->queue_head`, leaking grant buffers and shifting later ACKs. `MSG_WINDOW_DUMP_ACK` is now dispatched and popped even after `destroy_id()`, and `qubes_reconnect()` drains stale queue entries.
- `qubes-gui-agent-wayland.service.in` has `WantedBy=default.targetgui-agent` instead of `WantedBy=default.target`.

Tested in a Fedora 41 container against `wlroots0.16-devel-0.16.2-3.fc41`, `gcc-14.3.1-4.fc41` with ASan/UBSan (`-Wall -Wextra -Werror`), and `cargo check` (`cargo-1.91.1-1.fc41`). Not tested inside a live Wayland AppVM (`qubes-gui-agent-wayland` is experimental `0.0.1` and not shipped in Qubes 4.3). Full proof: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1d43207f7e7cd6f4aea719b090b2accb237d05f7/proofs/QubesOS__qubes-gui-agent-wayland__clipboard-popup-dump-ack/README.md).

<details>
<summary>Before and after ASan/UBSan verification (Fedora 41, wlroots 0.16.2)</summary>

```text
gcc-14.3.1-4.fc41.x86_64
wlroots0.16-devel-0.16.2-3.fc41.x86_64
wayland-devel-1.24.0-1.fc41.x86_64
wayland-protocols-devel-1.45-1.fc41.noarch
=== Patches apply cleanly on f1d8c10 ===
=== BEFORE (stock f1d8c10) ===
test_wl: /tmp/wl/repo-stock/cbits/qubes_data_source.c:114: qubes_data_writer_write_data: Assertion `res > 0 && (size_t)res <= (size_t)handler->bytes_remaining && "Bad return from write()!"' failed.
[F03-ZERO-CLIP] exited=0 code=-1 signaled=1 sig=6
  f03_zero_clipboard rc=1
/run.sh: line 25:    76 Alarm clock             ./test_wl f03_blocking_pipe_and_normal
  f03_blocking_pipe rc=142
[F04-DUMP-ACK] queue_left=1 destroyed_buffers=1 (expected queue_left=0 destroyed_buffers=2)
  f04_dump_ack rc=1
test_pop: /tmp/wl/repo-stock/cbits/qubes_input.c:313: handle_focus: Assertion `seat->keyboard_state.focused_surface == NULL' failed.
[F03-POPUP-FOCUS-OUT] exited=0 code=-1 signaled=1 sig=6
  f03_popup_focus rc=1
WantedBy=default.targetgui-agent
=== AFTER (patched F03+F04) ===
[F03-ZERO-CLIP] exited=1 code=0 signaled=0 sig=0
[F03-NORMAL-AND-NONBLOCK] 13-byte paste & full-pipe non-blocking test PASSED!
[F04-DUMP-ACK] queue_left=0 destroyed_buffers=2 (expected queue_left=0 destroyed_buffers=2)
[F04-RECONNECT] queue_after_reconn=0 destroyed_buffers=3 (expected 0 and 3)
[F03-POPUP-FOCUS-OUT] exited=1 code=0 signaled=0 sig=0
WantedBy=default.target
```

</details>

<details>
<summary>Rust FFI build check (cargo check)</summary>

```text
Checking qubes-castable v0.1.0 (/tmp/wlc/wl/gui-rust/qubes-castable)
    Checking vchan-sys v0.1.0 (/tmp/wlc/wl/gui-rust/vchan-sys)
warning: function `NonZeroU8` is never used
   --> gui-rust/qubes-castable/src/lib.rs:239:6
    |
239 |     (NonZeroU8, u8),
    |      ^^^^^^^^^
    |
    = note: `#[warn(dead_code)]` (part of `#[warn(unused)]`) on by default
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `u8` is never used
   --> gui-rust/qubes-castable/src/lib.rs:239:17
    |
239 |     (NonZeroU8, u8),
    |                 ^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `NonZeroU16` is never used
   --> gui-rust/qubes-castable/src/lib.rs:240:6
    |
240 |     (NonZeroU16, u16),
    |      ^^^^^^^^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `u16` is never used
   --> gui-rust/qubes-castable/src/lib.rs:240:18
    |
240 |     (NonZeroU16, u16),
    |                  ^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `NonZeroU32` is never used
   --> gui-rust/qubes-castable/src/lib.rs:241:6
    |
241 |     (NonZeroU32, u32),
    |      ^^^^^^^^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `u32` is never used
   --> gui-rust/qubes-castable/src/lib.rs:241:18
    |
241 |     (NonZeroU32, u32),
    |                  ^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `NonZeroU64` is never used
   --> gui-rust/qubes-castable/src/lib.rs:242:6
    |
242 |     (NonZeroU64, u64),
    |      ^^^^^^^^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `u64` is never used
   --> gui-rust/qubes-castable/src/lib.rs:242:18
    |
242 |     (NonZeroU64, u64),
    |                  ^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `NonZeroI8` is never used
   --> gui-rust/qubes-castable/src/lib.rs:243:6
    |
243 |     (NonZeroI8, i8),
    |      ^^^^^^^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `i8` is never used
   --> gui-rust/qubes-castable/src/lib.rs:243:17
    |
243 |     (NonZeroI8, i8),
    |                 ^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `NonZeroI16` is never used
   --> gui-rust/qubes-castable/src/lib.rs:244:6
    |
244 |     (NonZeroI16, i16),
    |      ^^^^^^^^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `i16` is never used
   --> gui-rust/qubes-castable/src/lib.rs:244:18
    |
244 |     (NonZeroI16, i16),
    |                  ^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `NonZeroI32` is never used
   --> gui-rust/qubes-castable/src/lib.rs:245:6
    |
245 |     (NonZeroI32, i32),
    |      ^^^^^^^^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `i32` is never used
   --> gui-rust/qubes-castable/src/lib.rs:245:18
    |
245 |     (NonZeroI32, i32),
    |                  ^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `NonZeroI64` is never used
   --> gui-rust/qubes-castable/src/lib.rs:246:6
    |
246 |     (NonZeroI64, i64),
    |      ^^^^^^^^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: function `i64` is never used
   --> gui-rust/qubes-castable/src/lib.rs:246:18
    |
246 |     (NonZeroI64, i64),
    |                  ^^^
    |
    = note: this warning originates in the macro `unsafe_castable_nonzero` (in Nightly builds, run with -Z macro-backtrace for more info)

warning: `qubes-castable` (lib) generated 16 warnings
    Checking qubes-gui v0.1.0 (/tmp/wlc/wl/gui-rust/qubes-gui)
    Checking vchan v0.1.0 (/tmp/wlc/wl/gui-rust/vchan)
    Checking qubes-gui-agent-proto v0.1.0 (/tmp/wlc/wl/gui-rust/qubes-gui-agent-proto)
    Checking qubes-gui-connection v0.1.0 (/tmp/wlc/wl/gui-rust/qubes-gui-connection)
    Checking qubes-gui-rust-parts v0.0.1 (/tmp/wlc/wl)
    Finished `dev` profile [unoptimized + debuginfo] target(s) in 0.81s
```

</details>

Written with AI assistance.
