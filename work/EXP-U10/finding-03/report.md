# EXP-U10-03: `qubes-gui-agent-wayland` crashes (`SIGABRT`) on 0-byte `MSG_CLIPBOARD_DATA` paste and XDG popup `XCB_FOCUS_OUT`, and blocks on full client paste pipes

In `qubes-gui-agent-wayland` (`qubes-compositor`), pasting an empty (`untrusted_len = 0`) `MSG_CLIPBOARD_DATA` payload or unfocusing an XDG popup window (`MSG_FOCUS` `XCB_FOCUS_OUT`) triggers deterministic `assert()` failures (`SIGABRT`, killing the entire Wayland compositor and all apps in the qube), and client paste pipes are not set `O_NONBLOCK` before synchronous `write()` on the compositor event loop.

## Affected versions and configuration
- Upstream `QubesOS/qubes-gui-agent-wayland` `0.0.1` (`main` `f1d8c10`), tested against Fedora 41 `wlroots0.16-0.16.2-3.fc41` (`common.h:4-7` enforces `#ifdef NDEBUG #error`, so assertions are active in all builds).
- Configuration: Opt-in `qubes-gui-agent-wayland`. Crosses a VM trust boundary when paired with an opt-in GUI domain (`sys-gui`, `sys-gui-vnc`, or `sys-gui-gpu`), and also triggers during normal desktop popup and clipboard use under `dom0`.

## Root cause
1. 0-byte clipboard paste `SIGABRT` (`cbits/qubes_data_source.c:101-125`): `UntrustedHeader::validate_length()` accepts `MSG_CLIPBOARD_DATA` with `untrusted_len == 0`. `qubes_data_source_create()` creates a `qubes_clipboard_data` with `data->size = 0`. When any client pastes, `qubes_data_writer_write_data()` calls `write(fd, data->data, 0)`, which returns `0` and hits `assert(res > 0 && ... && "Bad return from write()!")`.
2. Blocking client paste `fd` (`cbits/qubes_data_source.c:134-160`): `qubes_data_source_send()` calls `qubes_data_writer_write_data()` synchronously on the raw `fd` received from a Wayland client over `SCM_RIGHTS` without setting `O_NONBLOCK`, stalling the single-threaded compositor if the pipe buffer is full.
3. XDG popup `XCB_FOCUS_OUT` `SIGABRT` (`cbits/qubes_input.c:308-323`): on `XCB_FOCUS_OUT` when `seat->keyboard_state.focused_surface` is an `xdg_popup`, `handle_focus()` calls `wlr_xdg_popup_destroy(previous->popup)` and immediately runs `assert(seat->keyboard_state.focused_surface == NULL)` before line 322's `wlr_seat_keyboard_notify_clear_focus(seat)`. In `wlroots 0.16`, `wlr_seat_keyboard_state` only listens to `wlr_surface->events.destroy` (`wlr_seat.h:211`), not `wlr_xdg_popup` destruction, so `focused_surface` is still non-NULL and `qubes-compositor` aborts.

## Verification (Evidence tier: real source + Fedora 41 `wlroots 0.16.2` + ASan/UBSan)
| Test | Stock `f1d8c10` | With Patch |
|---|---|---|
| Paste after 0-byte `MSG_CLIPBOARD_DATA` | `SIGABRT` (`sig=6` at `qubes_data_source.c:114`) | Clean EOF (`exit 0`) |
| Paste into full blocking client pipe + 13-byte normal paste | Deadlocks compositor (`SIGALRM` timeout, `rc=142`) | Non-blocking + 13-byte paste verified (`exit 0`) |
| `MSG_FOCUS` (`XCB_FOCUS_IN` -> `XCB_FOCUS_OUT`) on real `wlr_xdg_popup` | `SIGABRT` (`sig=6` at `qubes_input.c:313`) | Focus cleared cleanly (`exit 0`) |

## Minimal fix
- `patch/qubes-gui-agent-wayland-clipboard-and-popup-focus.patch` (orthogonal to open PR `qubes-gui-agent-wayland#1`):
  - Close `fd` immediately when `source->data->size == 0`, set `O_NONBLOCK` via `fcntl()` in `qubes_data_source_send()`, and guard `bytes_remaining == 0` and `res == 0` in `qubes_data_writer_write_data()`.
  - Clear seat keyboard focus via `wlr_seat_keyboard_notify_clear_focus(seat)` before asserting `focused_surface == NULL` in `handle_focus()`.
