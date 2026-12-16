BLOCKING: none

NON-BLOCKING:
- Smallest fix | Read `_NET_WORKAREA` from offset zero through the selected desktop, reject a short reply through the existing fallback, and use the selected entry. The diff does only that.
- State ownership | `update_work_area()` owns the work area (`gui-daemon/xside.c:473`). Lines 515–520 compute and request the prefix, 535 and 546 check and report its length, 552 selects the entry, 553–566 validate and report its coordinates, and 574–581 store and log them. No duplicate calculation, filter or scheduling path.
- Existing helpers | Searched for `XGetWindowProperty`, `wm_workarea`, `_NET_WORKAREA`, `desktop_coordinates_size`, `update_work_area` and test fixtures. The patch reuses `desktop_coordinates_size` at `gui-daemon/xside.c:463` and the fallback at 535–550. `qubes_get_all_atom_properties()` at 650 reads `XA_ATOM`, not `XA_CARDINAL`. The microphone tests provide no applicable fixture.
- Deletions | No functional hunk or branch to remove. The separate pointer at `gui-daemon/xside.c:517,552` preserves the allocation address for `XFree()` at 583. No tests were added or changed, so none exercise only a guard.
- Behaviour beyond the bug | The request now reads preceding desktop entries, and the diagnostic reports the expected prefix length. Comparison operators, coordinate limits, defaults and global X error handling remain unchanged. At startup, a short property still fails the existing size check at `gui-daemon/xside.c:585–592` when no previous work area exists. The fix covers an already running daemon.
- Submission scope | `DECISION.md` records no shipped window manager producing the mismatch and no independent user report. The code shape is acceptable, but the decision whether to keep the existing PR open remains separate under C0.2 and C0.4.

CHOICE: n/a

VERDICT: ship
