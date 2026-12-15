# Proof: `qubes-gui-agent-wayland` clipboard paste crash/deadlock, popup focus-out crash, `MSG_WINDOW_DUMP_ACK` leak, and `.service` typo

- **Target repo:** `QubesOS/qubes-gui-agent-wayland` `for-review` (`f1d8c106146e`)
- **Environment:** Fedora 41 container (`gcc-14.3.1-4.fc41.x86_64`, `wlroots0.16-devel-0.16.2-3.fc41.x86_64`, `wayland-devel-1.24.0-1.fc41.x86_64`, `wayland-protocols-devel-1.45-1.fc41.noarch`, `cargo-1.91.1-1.fc41.x86_64`, ASan/UBSan)
- **Files:** `patch.diff`, `before-after-wayland-asan.log`, `cargo-check.log`

## Summary of Results

| Check | Stock `f1d8c10` | With Patch |
|---|---|---|
| 0-byte `MSG_CLIPBOARD_DATA` paste | `SIGABRT` (`qubes_data_source.c:114`) | Clean EOF (`exit 0`) |
| Full blocking client paste pipe + 13-byte normal paste | Deadlocks event loop (`SIGALRM`, `rc=142`) | Non-blocking + 13-byte paste verified (`exit 0`) |
| `XCB_FOCUS_OUT` on `wlr_xdg_popup` | `SIGABRT` (`qubes_input.c:313`) | Focus cleared cleanly (`exit 0`) |
| `MSG_WINDOW_DUMP_ACK` after window close | `queue_left=1`, `destroyed_buffers=1` (1 grant buffer leaked) | `queue_left=0`, `destroyed_buffers=2` |
| GUI daemon reconnect with un-ACKed dump | Stale `qubes_link` stays in `queue_head` | Drained cleanly (`queue_after_reconn=0`, `destroyed_buffers=3`) |
| `qubes-gui-agent-wayland.service.in` `[Install]` | `WantedBy=default.targetgui-agent` | `WantedBy=default.target` |
| `cargo check` (`src/qubes.rs`) | Clean | Clean (0 warnings in `qubes-gui-rust-parts`) |

## Scope and Caveats
- Verified against real `wlroots 0.16.2` headers/libraries with ASan/UBSan and `cargo check` in a Fedora 41 container; not booted inside a live Wayland AppVM (`qubes-gui-agent-wayland` is experimental `0.0.1` and not shipped in Qubes 4.3).
- Orthogonal to open PR `QubesOS/qubes-gui-agent-wayland#1`.
