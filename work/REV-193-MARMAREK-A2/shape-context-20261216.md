# Context for the shape review of QubesOS/qubes-gui-daemon#193 (tree acc76afad3e954f63625a59c3c0e0649288f4e60)

Maintainer review comment being answered (marmarek, inline on gui-daemon/xside.c, 2026-12-15T11:53:17Z):
"This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if vm_window->map_request_pending || vm_window->local_frame_winid?"

Main (4d8c2519) has no map_request_pending field; the reviewed head 63761e0a introduced it together with X server queries in handle_map(). This tree drops those queries and applies the condition he named in validate_override_redirect(), next to the existing is_mapped check.

What the diff must do:
- Refuse a change of override-redirect while the window is mapped (existing), framed by the window manager (local_frame_winid, set in process_xevent_reparent()), or while a MapRequest from qubes-guid may still be handled by the window manager (map_request_pending).
- map_request_pending is set by every XMapWindow() of a window without override-redirect: handle_map() and moveresize_vm_window() (the latter maps again after the size protection in validate_override_redirect() turns override-redirect off). The tray path in process_xevent_xembed() maps a docked window, for which validate_override_redirect() already returns 0, so it is left alone.
- MapNotify clears the flag only if its serial is not older than the XMapWindow() request: after unmap and a second map, the MapNotify of the first map can still be queued while the window manager holds the second MapRequest.
- Without override-redirect the X server sends a MapRequest to the window manager instead of mapping; XUnmapWindow() before the window manager handles it does nothing, so the window manager can frame and map the window later.

The repository has no C unit-test harness (the C daemon is checked by building with -Werror and a live dom0 run), so the branch is one fix commit with no test commit.

Build: make all BACKEND_VMM=xen with -Werror, 12 compiler calls, 0 warnings; black clean (main and this commit, Fedora 41 container).
