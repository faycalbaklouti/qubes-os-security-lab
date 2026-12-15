1. The smallest fix is to clear override-redirect on a `MSG_MAP` when the X server shows the window is not directly under the root window. The flag must already be on the server at that point. For a window manager that frames without a server grab, the same check runs again on `ReparentNotify`. The diff does only that: one helper and two call sites, with no other edits.

2. The function that owns this decision is `validate_override_redirect()` (xside.c:2284). Its own caller describes it as deciding whether the window "is (still) entitled for the override-redirect flag" (xside.c:2486). The new check can't go there, because it has to run after the `XChangeWindowAttributes()` at xside.c:3892. PLAN.md gives that ordering argument and the 27/105 figure for the build that only had the reparent-time check. Places in the tree that compute, filter or schedule the same thing:
   - Whether the window is framed: the new `XQueryTree()` parent test at xside.c:2033-2038, and `local_frame_winid` from the event at xside.c:2063-2066. The helper doesn't trust the event and asks the server, which is the stated reason for keeping both.
   - When the check runs: xside.c:3896 in `handle_map()` and xside.c:2076 in `process_xevent_reparent()`. Both are calls to the same helper, not copies of it.
   - Clearing or applying the flag with unmap and map: the new helper at xside.c:2044-2051, `moveresize_vm_window(..., true)` at xside.c:2170-2182, and the direct clear on an unmapped window in `handle_dock()` at xside.c:3932-3941. That makes three places that write `CWOverrideRedirect`.
   - Which callers can lower the flag: `validate_override_redirect()` is called at xside.c:2487 (configure), 3297 (create) and 3889 (map).

3. I searched for `XQueryTree`, `local_frame_winid`, `validate_override_redirect`, `moveresize_vm_window`, the `override_redirect` writes, `CHECK_NONMANAGED_WINDOW`, and the `UnmapNotify`/`MapNotify` handlers.
   - `moveresize_vm_window(g, w, true)` already does the unmap, attribute change and map sequence. Calling it would also issue an `XMoveResizeWindow` while the window is still override-redirect inside the frame, so it is not a drop-in replacement.
   - `restack_windows()` (xside.c:3799) shows the repository's `XQueryTree()` and `XFree()` idiom, and the new code follows it.
   - qubes-guid has no `UnmapNotify` handler for local windows, so the helper's unmap and map don't feed back into `is_mapped`.
   - There is no C test fixture in the repository (guide: "No C unit-test harness exists in-repo").

4. I would delete nothing.
   - The `is_mapped` unmap and map branch (xside.c:2046-2047 and 2050-2051) never runs from `handle_map()`, which returns early at xside.c:3865 and sets `is_mapped` only at 3901. It is needed from the `ReparentNotify` path, when the window manager frames an already mapped window.
   - When `XQueryTree()` fails, the code falls through and clears the flag. That fails closed and is cheap.
   - The diff adds no tests, so no test exercises a guard instead of a behaviour.

5. The only public behaviour change is the documented one: a window mapped again with override-redirect while its frame still exists now maps as a managed window. The cost is one `XQueryTree()` round trip per override-redirect `MSG_MAP` and per `ReparentNotify` of an override-redirect window. Non-override-redirect windows return before the query. There is one new stderr line at `log_level > 0`, worded like the one in `handle_dock()`. No option, default, protocol field, limit or existing test changes.

BLOCKING: none

NON-BLOCKING:
- xside.c:2044-2051 repeats the unmap, `XChangeWindowAttributes` and map sequence of `moveresize_vm_window()` (xside.c:2170-2182), so the tree now has a third place writing `CWOverrideRedirect` (with `handle_dock()` at 3932-3941). It can't be swapped for a `moveresize_vm_window(g, vm_window, true)` call without adding an in-frame `XMoveResizeWindow`. | Keep it as it is. Say in the PR text that the unmap and map follows fd57b24 and 678d5bd, so the copy reads as deliberate.
- The reparent-time call (xside.c:2074-2076) is backed only by reasoning about i3. PLAN.md's "map-time call only" row has "0 expected" and "some expected", not measured counts. | Keep the hunk. Don't present that row as a measurement in the PR or commit text, and quote only the i3 result actually measured on the shipped build (105/105 → 0).
- The commit body is long for this repository (median body about 4 lines). Every paragraph carries a fact a reviewer needs: cause, the two paths, why the check runs at map time and again on reparent, the i3 limitation, and the behaviour change. | No cut. Keep `Fixes QubesOS/qubes-issues#11351` as the last line.

CHOICE: n/a

VERDICT: ship
