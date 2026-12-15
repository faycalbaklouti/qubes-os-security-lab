# EXP-U10-04: `qubes-gui-agent-wayland` drops `MSG_WINDOW_DUMP_ACK` on closed windows and daemon reconnects, permanently leaking Xen grant buffers; broken `.service` `WantedBy` target

Whenever a Wayland window or popup closes while its `MSG_WINDOW_DUMP_ACK` is in flight from `qubes-gui-daemon` (or whenever `qubes-gui-daemon` reconnects), `qubes-compositor` drops the ACK without popping its global `server->queue_head` grant-buffer FIFO, permanently leaking `/dev/xen/gntalloc` grant pages and shifting subsequent windows' ACKs. Also, `qubes-gui-agent-wayland.service.in` has a concatenated typo `WantedBy=default.targetgui-agent`.

## Affected versions and configuration
- Upstream `QubesOS/qubes-gui-agent-wayland` `0.0.1` (`main` `f1d8c10`).
- Configuration: Opt-in `qubes-gui-agent-wayland` (with protocol `>= 1.7` GUI daemon, the default in Qubes 4.2/4.3/4.4).

## Root cause
1. Dropped `MSG_WINDOW_DUMP_ACK` after `MSG_DESTROY` (`src/qubes.rs:48-57, 93-114` and `cbits/qubes_input.c:625, 706`): `qubes_output_dump_buffer()` (`cbits/qubes_output.c:144-169`) increments `buffer->refcount++` and appends each dumped grant buffer to the global `server->queue_head` FIFO. `qubes-gui-daemon` (`xside.c:3915`) sends `MSG_WINDOW_DUMP_ACK` with `hdr.window = vm_window->remote_winid`. If the client closes that window or popup before the ACK arrives, `destroy_id()` zeroes `*v = ptr::null_mut()` in `QubesData.map`; `on_fd_ready()` then skips calling `qubes_parse_event` because `userdata.is_null()` (and `qubes_parse_event` also rejects `!output` for every type except `MSG_KEYMAP_NOTIFY`). Each closed popup or window with an in-flight dump permanently leaves an extra buffer pinned in `server->queue_head`.
2. Stale queue entries across GUI daemon reconnect (`cbits/qubes_input.c:588-610`): on reconnect (`msg_type == 2`), `qubes_recreate_window()` re-dumps every window's buffer onto `server->queue_head` without draining un-acknowledged entries from the previous daemon connection.
3. Broken systemd `[Install]` target (`qubes-gui-agent-wayland.service.in:12`): `WantedBy=default.targetgui-agent` has trailing `gui-agent` text concatenated onto `default.target`.

## Verification (Evidence tier: real source + Fedora 41 `wlroots 0.16.2` + ASan/UBSan + `cargo check`)
| Check | Stock `f1d8c10` | With Patch |
|---|---|---|
| Popup `win 1` closes before `MSG_WINDOW_DUMP_ACK(1)`, followed by `MSG_WINDOW_DUMP_ACK(2)` | `queue_left=1`, `destroyed_buffers=1` (1 grant buffer leaked) | `queue_left=0`, `destroyed_buffers=2` (0 leaks under ASan/LSan) |
| Daemon reconnect with 1 un-ACKed frame in `server->queue_head` | Stale `qubes_link` leaked in `queue_head` | Drained cleanly (`queue_after_reconn=0`, `destroyed_buffers=3`) |
| Rust FFI build (`cargo check`) & `.service.in` | `WantedBy=default.targetgui-agent` | `cargo check` clean; `WantedBy=default.target` |

## Minimal fix
- `patch/qubes-gui-agent-wayland-dump-ack-queue-and-service.patch`:
  - Forward `MSG_WINDOW_DUMP_ACK` in `src/qubes.rs` even when `self.map` holds `null_mut()`, handle `MSG_WINDOW_DUMP_ACK` in `qubes_parse_event()` via `wl_container_of(backend->views, server, views)` before the `if (!output)` early return, drain `server->queue_head` on reconnect, and fix `WantedBy=default.target`.
