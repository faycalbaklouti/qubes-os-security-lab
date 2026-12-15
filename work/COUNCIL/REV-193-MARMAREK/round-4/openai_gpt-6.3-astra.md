BLOCKING: none

NON-BLOCKING:
- Smallest fix | Keep override-redirect unchanged while a map request is pending or the window still has a frame, as [marmarek proposed](https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4928925920). The diff does only that and adds the pending-request tracking missing from `main`.
- State ownership | `gui-daemon/xside.c:2295-2297` owns the decision. `map_vm_window()` at `:2024-2031` records requests for both callers at `:2158` and `:3883`. `process_xevent_mapnotify()` at `:2823-2825` clears them. Keep both fields at `gui-daemon/xside.h:130-131`: an older notification must not clear a newer request.
- Existing helpers | I searched `gui-daemon/` for `XMapWindow`, `XNextRequest`, serial comparisons, `local_frame_winid` and `validate_override_redirect`. The existing validator and frame tracking at `xside.c:2042-2045` cover the other two conditions. The remaining direct map at `:2954` is for docked windows, already excluded at `:2286-2287`.
- Removals | The comment at `gui-daemon/xside.c:2822` repeats `:2022-2023` and could go. Keep every executable hunk. No tests changed or merely exercise a guard. The repository's only test fixture covers microphone handling.
- Behaviour beyond the reported symptom | Immediate reuse of a framed window as a popup can produce a managed window. A redundant map can also leave the pending flag set until the next qualifying notification. Keep both cases distinct in the review reply. The size limit, its comparison operator, defaults and existing tests are unchanged. I reviewed the source, not the live results.

CHOICE: n/a

VERDICT: ship
