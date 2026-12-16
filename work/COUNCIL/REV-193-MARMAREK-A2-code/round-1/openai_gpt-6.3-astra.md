BLOCKING: none

NON-BLOCKING:
- Smallest fix | Preserve override-redirect while a window is mapped, framed or awaiting a managed map. The diff does only that.
- State ownership | `gui-daemon/xside.c:2294-2296` keeps the decision in `validate_override_redirect()`. `map_vm_window()` records the request at `:2091-2095` for both callers (`:2158`, `:3881`). `process_xevent_mapnotify()` clears it at `:2821-2823`. `gui-daemon/xside.h:126-129` stores the per-window state. No duplicated decision.
- Existing helpers | Searched for `XMapWindow`, `XNextRequest`, serial comparisons, `local_frame_winid` and validation callers. The patch reuses `process_xevent_reparent()` at `gui-daemon/xside.c:2022-2032` and the existing validator. No existing request-tracking helper or C test fixture covers this.
- Deletions | None. Removing either map call site leaves a managed map untracked. Removing the serial comparison lets an older queued notification clear a newer request. The event serial records the last request processed by the server. ([x.org](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.pdf?utm_source=openai#page=216)) No tests were added or changed.
- Scope | The existing size limit, forced disable, docked-window handling and defaults remain intact. No protocol change. The supplied context reports a clean build and lint run; live GUI verification was outside this review.

CHOICE: n/a

VERDICT: ship
