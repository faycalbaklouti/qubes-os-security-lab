BLOCKING: none

NON-BLOCKING:
- Commit message causal gap on minimized windows (T7): `"xfwm4 keeps the frame of a minimized window"` omits that the qube sends `MSG_UNMAP` while the window is minimized; minimizing alone leaves `vm_window->is_mapped` set to `1` in `xside.c`, and only `MSG_UNMAP` (`xside.c:4334`) clears `is_mapped` while `XUnmapWindow` on the already-iconified client window leaves `xfwm4`'s frame in place. | Clarify in words in that clause that `xfwm4` keeps a minimized window's frame when the qube unmaps it via `MSG_UNMAP`.

CHOICE: Option C from PLAN.md (checking the current X server parent in one shared helper right after `handle_map()` sets `CWOverrideRedirect` and again in `process_xevent_reparent()`), because it keeps override-redirect enforcement in `xside.c` with the conditional unmap-and-remap sequence used in https://github.com/QubesOS/qubes-gui-daemon/commit/fd57b24 and https://github.com/QubesOS/qubes-gui-daemon/commit/678d5bd, incurs an `XQueryTree` round trip only when a window has `override_redirect` set rather than on every configure event (https://github.com/QubesOS/qubes-gui-daemon/commit/c004e73), avoids Option A's 123-line request-serial tracking, and closes the stale-`local_frame_winid` race left open by Option B across both grabbing (`xfwm4`) and non-grabbing (`i3`) window managers (https://github.com/QubesOS/qubes-gui-daemon/pull/172).

VERDICT: ready after the non-blocking changes
