# EXP-U22-02: `qubes-gui` (`gui-agent/vmside.c`) unchecked `XGetWindowAttributes()` in `process_xevent_map()` and `handle_configure()`

Two of the nine `XGetWindowAttributes()` calls in `gui-agent/vmside.c` ignore the return value without initializing `XWindowAttributes attr`. When a client inside the qube destroys a window before `qubes-gui` processes its queued `MapNotify` or an incoming `MSG_CONFIGURE`, `XGetWindowAttributes()` fails (`BadWindow`, ignored by `dummy_handler`) and leaves `attr` uninitialized on the stack. `process_xevent_map()` then sends 4 uninitialized stack bytes as `map_info.override_redirect` in `MSG_MAP` and branches on `!attr.override_redirect`, while `handle_configure()` logs uninitialized stack coordinates when `log_level > 0`.

## Scope and Threat-Model Classification

- Component: `QubesOS/qubes-gui-agent-linux` (`4.3.21` and `main` `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`, `gui-agent/vmside.c`)
- Severity: `LOW` (non-security intra-qube / protocol hygiene)
- Upstream disposition: `tracker-only (code analysis, no user report)`
- Boundary and impact: Client X11 app inside a qube -> `qubes-gui` in the same qube -> `MSG_MAP` to that qube's GUI daemon (`dom0` or `sys-gui*`). In Qubes OS, all X11 clients in a standard qube share one security domain, and the receiving GUI daemon is already more privileged over that qube's GUI session than the qube itself.
- Duplicate check: Checked Tracker Advisories 09 and 29, `patches/qubes-gui-agent-linux.patch`, `EXP-U10`, and `QubesOS/qubes-gui-agent-linux` PRs `#278`, `#279`, and `#280`. None touch `process_xevent_map()` or `handle_configure()`.

## Root Cause

- `gui-agent/vmside.c:1049` (`main`; line `1030` in `4.3.21`):
  `process_xevent_map()` calls `send_window_state(g, window)` and `XGetWindowAttributes(g->display, window, &attr)` without checking whether `XGetWindowAttributes()` returned `1`. On failure, `attr.override_redirect` retains whatever 4 bytes sat in that stack slot (`0xaaaaaaaa` under `-ftrivial-auto-var-init=pattern`), which is written to `map_info.override_redirect` (`write_message(g->vchan, hdr, map_info)`) and tested in `if (!attr.override_redirect)`.
- `gui-agent/vmside.c:2505-2517` (`main`; lines `2257-2269` in `4.3.21`):
  `handle_configure()` calls `XGetWindowAttributes(g->display, winid, &attr)` without checking the return status, then prints `attr.x, attr.y, attr.width, attr.height` when `g->log_level > 0`.

## Fix and Verification

`patch/qubes-gui-agent-linux-f02-main.patch` (and `qubes-gui-agent-linux-f02-r43.patch` for `4.3.21`) checks `if (XGetWindowAttributes(g->display, window, &attr) != 1) return;` at the start of `process_xevent_map()` (before marking the destroyed window mapped or sending `MSG_WINDOW_FLAGS` / `MSG_MAP`, since its `DestroyNotify` follows next) and records `have_attr = (XGetWindowAttributes(...) == 1)` in `handle_configure()` so previous geometry is logged only when valid.

Verified in `poc/verify_f02.sh` (`poc/before-after.log`) with `Xvfb` and Clang `-Wall -Wextra -Werror -fsanitize=address,undefined -ftrivial-auto-var-init=pattern`:

| Case (`main` `2ff799a` and `4.3.21`) | Stock | Patched |
|---|---|---|
| `caseA` (map + immediate destroy of `0x400001`) | `MSG_MAP` sent with `body=00000000aaaaaaaa` (`U22-UNINIT-OUT`, `rc=77`) | `MSG_MAP` skipped; clean `MSG_UNMAP` + `MSG_DESTROY` (`rc=0`) |
| `caseB` (`MSG_CONFIGURE` to destroyed `0x400001` and live `0x400002` with `-v`) | Logs `was -1431655766 -1431655766` (`0xaaaaaaaa`) for `0x400001` | Skips dead-window log; logs `was 50 40, w/h 220 160 (was 120 90)` for `0x400002` |
| Agent protocol seed regression (`main` and `4.3.21`) | n/a | All seeds pass (`rc=0`) |
