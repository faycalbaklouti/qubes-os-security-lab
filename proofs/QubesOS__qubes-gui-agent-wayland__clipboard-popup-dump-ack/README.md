# qubes-gui-agent-wayland, harness check: clipboard and popup aborts, a dump-ack leak and a unit file typo

A harness built against real wlroots 0.16.2 with ASan and UBSan showed five problems in the experimental Wayland GUI agent, and the patch fixed all five. A 0-byte paste and focus leaving a popup each aborted on an assertion. A full blocking paste pipe stalled the event loop. A window dump acknowledged after its window closed kept a grant buffer. The systemd unit also had a typo in its `WantedBy=` line. The agent, version 0.0.1, is not shipped in Qubes 4.3. The raw output is in [`before-after-wayland-asan.log`](before-after-wayland-asan.log), and the patch is [`patch.diff`](patch.diff).

No pull request was opened for these fixes, so they stay in this tracker. The `for-review` branch of the repository has had no upstream commit since `f1d8c106` of 16 October 2023. The only pull request there is ours, [QubesOS/qubes-gui-agent-wayland#1](https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1), which had no maintainer reaction on 18 December 2026. The patch here doesn't touch `cbits/qubes_clipboard.c`, the only file that pull request changes now.

## Result

| Check | Stock | Patched |
|---|---|---|
| 0-byte paste | abort (`SIGABRT`) | clean end of data |
| full blocking paste pipe, then a 13-byte paste | event loop stuck (`rc=142`) | paste works |
| focus leaves a popup | abort (`SIGABRT`) | focus cleared |
| dump ACK after the window closed | 1 grant buffer leaked | no leak |
| reconnect of the GUI daemon with a pending dump | stale entry left in the queue | queue drained |
| install line of the unit file | typo | fixed |
| `cargo check` | clean | clean |

The exact results for `f1d8c10`, stock and with the patch:

- 0-byte `MSG_CLIPBOARD_DATA` paste: `SIGABRT` (`qubes_data_source.c:114`) with stock, and a clean EOF (`exit 0`) with the patch.
- Full blocking client paste pipe + 13-byte normal paste: stock deadlocks the event loop (`SIGALRM`, `rc=142`). With the patch the pipe is non-blocking, and the 13-byte paste was verified (`exit 0`).
- `XCB_FOCUS_OUT` on `wlr_xdg_popup`: `SIGABRT` (`qubes_input.c:313`) with stock, and focus cleared cleanly (`exit 0`) with the patch.
- `MSG_WINDOW_DUMP_ACK` after window close: `queue_left=1`, `destroyed_buffers=1` with stock (1 grant buffer leaked), and `queue_left=0`, `destroyed_buffers=2` with the patch.
- GUI daemon reconnect with an un-ACKed dump: with stock a stale `qubes_link` stays in `queue_head`. With the patch the queue is drained cleanly (`queue_after_reconn=0`, `destroyed_buffers=3`).
- The `[Install]` section of `qubes-gui-agent-wayland.service.in`: `WantedBy=default.targetgui-agent` with stock, `WantedBy=default.target` with the patch.
- `cargo check` (`src/qubes.rs`): clean with both, and 0 warnings in `qubes-gui-rust-parts` with the patch.

The harness output before and after the patch, from `before-after-wayland-asan.log`:

```text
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

## What was tested

- Target: `QubesOS/qubes-gui-agent-wayland` `for-review` (`f1d8c106146e`).
- Environment: Fedora 41 container (`gcc-14.3.1-4.fc41.x86_64`, `wlroots0.16-devel-0.16.2-3.fc41.x86_64`, `wayland-devel-1.24.0-1.fc41.x86_64`, `wayland-protocols-devel-1.45-1.fc41.noarch`, `cargo-1.91.1-1.fc41.x86_64`, ASan/UBSan).

## Not covered

- A live Wayland AppVM. The container checks used real `wlroots 0.16.2` headers and libraries. The agent was not booted in a qube, because it isn't shipped in Qubes 4.3.

## Files

- [`patch.diff`](patch.diff): the patch, for `cbits/qubes_data_source.c`, `cbits/qubes_input.c`, `qubes-gui-agent-wayland.service.in` and `src/qubes.rs`.
- [`before-after-wayland-asan.log`](before-after-wayland-asan.log): the harness run, stock and patched.
- [`cargo-check.log`](cargo-check.log): the Rust check.

Models used: tests by a model that no record names, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
