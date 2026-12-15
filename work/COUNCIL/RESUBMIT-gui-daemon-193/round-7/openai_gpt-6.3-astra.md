BLOCKING: none

NON-BLOCKING:
- Smallest fix | Clear override-redirect when the server reports a framed window, checking after setting the attribute and again on reparenting. The diff does only that.
- State ownership | `handle_map()` owns the requested flag at `gui-daemon/xside.c:3889–3896`. `process_xevent_reparent()` updates the cached frame at `:2063–2066` and requests the second check at `:2076`. Only `clear_override_redirect_if_framed()` checks the current parent and clears the flag at `:2031–2051`. Keep both calls.
- Existing helpers | Searched `override_redirect`, `local_frame_winid`, `XQueryTree`, `CWOverrideRedirect` and map/unmap calls. `validate_override_redirect()` at `:2284` checks policy, not current parentage. `restack_windows()` at `:3809` queries the root. `moveresize_vm_window()` at `:2172–2182` also moves and resizes the window before changing the flag. Reusing it would introduce an unwanted geometry change.
- Deletions and tests | Delete no hunks or branches. The mapped-window unmap/map sequence follows [the existing implementation](https://github.com/QubesOS/qubes-gui-daemon/commit/678d5bd). No tests changed. The planned live checks exercise window behavior rather than individual guards. Their results were not independently verified here.
- Behavior beyond the reported symptom | A rapid remap before frame release now produces a managed window. A failed parent query also clears the flag. The i3 exposure remains until `ReparentNotify` is handled, as the commit explains. No existing operators, defaults, protocol fields or tests change.

CHOICE: n/a

VERDICT: ship
