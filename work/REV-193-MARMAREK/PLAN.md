# REV-193-MARMAREK plan: answer marmarek on QubesOS/qubes-gui-daemon#193

Problem: a malicious qube can get qubes-guid to set override-redirect on a window that the window manager holds in a frame or is about to frame (a minimized window in xfwm4; map, unmap, map in quick succession), then move it over the frame's title bar with the qube name. marmarek on the reviewed head 63761e0a (inline 4928925920): "This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"

Asked for: that rule instead of the interaction around it. Not asked for: anything else (no new defence in depth, no ICCCM or frame-extents change).

## Options

A. His rule where qubes-guid already decides whether a window may change override-redirect: `validate_override_redirect()` keeps the flag of a mapped window today; extend that check to `is_mapped || map_request_pending || local_frame_winid`. Keep `map_request_pending` with its request serial from 63761e0a (`map_vm_window()` at the two `XMapWindow()` calls, cleared in `process_xevent_mapnotify()`). Drop the attribute query and early return in `handle_map()`, `window_parent_is_root()` with its X error handler entry, and the reparent-time clearing. About +22/-4 lines in 2 files, against +123/-7 now.
B. The same rule in `handle_map()` only, before `validate_override_redirect()`. Same tracking, but two places then decide whether the flag may change.
C. Option A with a plain bool instead of the serial. Three lines fewer, but a plain bool lets an older MapNotify clear the flag of a newer request (map, unmap, map), and i3 checks override-redirect without a server grab, so it can still frame the window.
D. Keep 63761e0a, or the unpushed 40-line revision (set the flag, then query the parent, recheck on ReparentNotify). Both are the kind of interaction the comment asks to remove.

## Trade-offs

- A vs B: A keeps one owner for "may this window change override-redirect", next to the existing mapped-window rule, for every caller (`handle_configure_from_vm()` already passes the current flag); B is local to the message but splits the rule.
- A vs C: the serial costs one field and one comparison and keeps an older MapNotify from clearing the flag of a newer request.
- Every option that refuses the flip changes one case: a window withdrawn and mapped again with override-redirect at once, while the WM still holds it, becomes a managed window. 63761e0a and the held revision do the same.
- Against 63761e0a, dropping the attribute query has two effects. (1) When the WM mapped the window again on its own (restore from minimized), the qube's MSG_MAP gives an `XMapWindow()` without effect, so the pending flag stays until the window's next map; if the qube then reuses that window as an override-redirect popup, it shows once as a normal window. Fail-safe; tested live and stated for the maintainer. (2) With a non-reparenting WM (`local_frame_winid` stays 0) such a window can still flip; there is no frame title bar to cover there.

## What the maintainers would prefer: A

- marmarek proposed exactly this rule (comment 4928925920).
- He put the mapped-window rule in `validate_override_redirect()` himself (fd57b24, "Prevent changing override-redirect of a mapped window", 2021); the repository guide lists that function as the helper to reuse (`references/repos/qubes-gui-daemon.md`, Reuse row).
- Guide section 7: fixes go in the owning layer; marmarek asks for clean, minimal history (#178, #98).

## Owner note (C1.2)

1. Owner: `validate_override_redirect()`; `local_frame_winid` (`process_xevent_reparent()`) and `map_request_pending` (`map_vm_window()`, `process_xevent_mapnotify()`) feed it.
2. Reused: `validate_override_redirect()`, `local_frame_winid`, `XNextRequest()`.
3. Siblings: `handle_create()`, `handle_map()`, `handle_configure_from_vm()` all call the validator; `handle_dock()` only clears the flag; `process_xevent_xembed()` maps docked windows and stays unchanged, because docked windows can't be override-redirect.
4. Places this patch will change: `struct windowdata` (2 fields); `map_vm_window()` (new, 2 callers); `moveresize_vm_window()`; `process_xevent_mapnotify()`; `validate_override_redirect()`; `handle_map()`.

## Verification plan

- `make all BACKEND_VMM=xen` (`-Werror`) and `black -l80 --check` on `main` and the revision (Fedora 41 container); RPMs of both with `rpm_spec/gui-daemon.spec.in`.
- Bare-metal Qubes OS 4.3.2 dom0 under the shared lock: xfwm4 with the stock 4.3.20 package, `main`, the revision, `main` again (5 minimized tries, 5 reuse-after-redundant-map tries, 105 race tries each); i3 4.25.1 with `main`, the revision, `main` again (105 race tries each). Every try records the frame and override-redirect state.
- Must-keep list with the qube's own GUI agent on `main` and the revision: xterm managed, override-redirect popup, minimize and restore, withdrawn-then-override-redirect after 1 s and at once, screen-sized override-redirect window, a popup that grows to the screen size (size-protection remap), a popup mapped again as a normal window (1 -> 0), zenity dialog, GTK context menu (xfce4-terminal right-click), tray icon, `xfwm4 --replace`. Whole-screen screenshots with the screensaver inhibited.
- Stock 4.3.20 packages back, `rpm -V` clean, throwaway qube removed.

## Decision

Round 1 (GPT 6.3 Astra: blocks on two points, both accepted; Gemini 4 Neon: ready after non-blocking changes; Gemini 4 Carbon timed out): option A, as prototyped (tree 9255fa52, +26/-5 in 2 files).

- Code unchanged by round 1. The serial comparison stays `(long)(ev->serial - serial) >= 0`, as libX11 compares serials.
- The ordering argument is backed by the xfwm4 4.18.0 and i3 4.25.1 sources (round-1/RESPONSES.md) and checked live per try.
- The stale pending flag after a redundant map is tested live and stated as the one extra trade-off, for the maintainer to decide; no attribute query comes back unasked.
- One squashed commit on `main`, force-pushed once, subject `xside: do not change override-redirect of a managed window` (58 characters); PR text and reply written again from the final diff and the proof.
- Reply answers marmarek's question first (yes, with the live result), then the one trade-off.
