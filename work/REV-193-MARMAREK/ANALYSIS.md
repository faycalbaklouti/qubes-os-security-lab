# REV-193-MARMAREK: state transitions under marmarek's rule (internal)

Base: `main` 4d8c2519 (unchanged since 5 Dec). Reviewed head: 63761e0a. Comment 4928925920 (marmarek, 2026-12-15T11:53:17Z, `gui-daemon/xside.c` line 3941 of 63761e0a):
"This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"

## State per window in qubes-guid

| field | set | cleared |
|---|---|---|
| `is_mapped` | `handle_map()` | MSG_UNMAP |
| `override_redirect` | `handle_create()`, `handle_map()` via `validate_override_redirect()`; forced off in `handle_configure_from_vm()` (size protection) and `handle_dock()` | same |
| `local_frame_winid` | ReparentNotify to a non-root parent (`process_xevent_reparent()`) | ReparentNotify to root |
| `map_request_pending` + serial (new on main; from 63761e0a) | `XMapWindow()` of a window without override-redirect (`handle_map()`, `moveresize_vm_window()`), serial from `XNextRequest()` | MapNotify whose serial is not older than that request (`process_xevent_mapnotify()`) |

## MSG_MAP that asks for a different override-redirect value

| window state when MSG_MAP arrives | `main` | with the rule |
|---|---|---|
| unmapped, child of root, no MapRequest of ours pending | flag changes | flag changes (unchanged; orclient `released`) |
| our MapRequest still pending at the WM (map, unmap, map: the race) | flag set, WM frames the override-redirect window later (bad) | refused, mapped as a managed window |
| WM still holds it in a frame (minimized in xfwm4; or withdraw not yet processed) | flag set inside the frame (bad) | refused, mapped (deiconified) as a managed window |
| mapped by the WM behind qubes-guid's back, inside its frame | flag set (bad) | refused (frame set) |
| override-redirect window mapped again as a normal window (1 -> 0) | flag changes | flag changes: `map_request_pending` is set only by a map without override-redirect, and a flip to override-redirect is refused while it is set; window managers don't frame override-redirect windows |

## Normal clients

- GTK and Qt menus, tooltips, combo popups: override-redirect from MSG_CREATE, never flipped. No change.
- Normal windows and dialogs: never override-redirect. Only the pending flag is set and cleared.
- Fullscreen: `_NET_WM_STATE` on a managed window (MSG_WINDOW_FLAGS), no flip. No change.
- A window reused as a popup after being withdrawn for a while (Qt `setWindowFlags()` on a hidden window, orclient `released`): the WM has unframed it and its last map was seen, so the flip is allowed. No change.
- Withdrawn and mapped again with override-redirect at once (orclient `quick`): the WM still holds it, so it stays a managed window. Behaviour change, the same as 63761e0a and the held revision.
- Size protection forcing the flag off: unchanged (still applied after the new check, as for mapped windows).

## Stale values only refuse more (fail-safe)

- `local_frame_winid` stays set until qubes-guid processes the ReparentNotify to root: flips are refused slightly longer.
- `map_request_pending` stays set when our `XMapWindow()` was a no-op (the window was already mapped, for example a MSG_MAP after the WM restored a minimized window). The window's next map clears it. Until then a flip makes it a managed window.
- No state lets the flag be set while the WM holds the window or still has a MapRequest of ours: the WM frames a window only when it handles a MapRequest (or when it restarts); our MapRequests stay covered by the pending flag until a map that the server processed after our last `XMapWindow()`; and the WM reparents before it maps, so qubes-guid sees the ReparentNotify before that MapNotify.

## Why the serial stays (not a plain bool)

Map, unmap and map in quick succession: the MapNotify of the first map can arrive after the second `XMapWindow()`. A plain bool would be cleared then, while the second MapRequest is still queued at the WM. xfwm4 re-reads the attribute under a server grab before framing, i3 does not (it uses the attribute reply it asked for when handling the MapRequest), so i3 could still frame the window after qubes-guid sets the flag.

## What 63761e0a has beyond the rule, and why it can go

- `XGetWindowAttributes()` in `handle_map()` ("mapped behind our back"): with a reparenting WM such a window is in a frame, which the rule covers. Non-reparenting WMs draw no title bar to cover.
- `window_parent_is_root()` (`XQueryTree()`) and its X error handler entry: duplicates what `local_frame_winid` tracks.
- Clearing the flag on ReparentNotify (unmap, clear, map): window managers don't frame override-redirect windows; xfwm4 checks under a grab, and i3 can't race because no flip is allowed while our MapRequest is pending.
- The early-return path in `handle_map()` and the `attr_serial` adjustments: only needed because of the attribute query.

## Earlier evidence that looks related, and isn't

The held 40-line revision's proof has an evidence build with "only the check in `handle_map()`" that left 30 of 105 i3 race tries framed with the flag. That build set the flag first and then checked the parent with `XQueryTree()`; it had no `map_request_pending`. It says nothing about this rule. The live i3 race below is the test for it.
