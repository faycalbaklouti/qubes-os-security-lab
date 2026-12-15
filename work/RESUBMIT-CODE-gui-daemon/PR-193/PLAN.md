# Plan: QubesOS/qubes-gui-daemon#193, revision of the code

Written by Claude Fable 5.2 (round 1, and this final form after round 3). Claude Opus 5.5 wrote the round-2 and round-3 revisions as refusal fallback while Fable was unavailable. Base: `main` `4d8c2519ec70`. Issue: QubesOS/qubes-issues#11351 (`security`, `P: major`). No review or comment on the PR.

## Problem

A qube can cover the `[qube-name]` title bar and the colored frame of its own window. qubes-guid accepts `override_redirect` in `MSG_MAP` whenever its own `is_mapped` flag is 0, but the window manager can still hold that window in a frame; qubes-guid then moves the window inside the frame on the qube's `MSG_CONFIGURE`.

Two ways lead there. xfwm4 keeps the frame of a minimized window when the qube sends `MSG_UNMAP`. And a `MSG_UNMAP` sent right after `MSG_MAP` reaches the X server before xfwm4 has handled the map request, so it unmaps nothing and xfwm4 frames and maps the window afterwards.

## Options

A. The code on the PR (123 insertions, 7 deletions): tracks outstanding map requests by X request serial, the frame from `ReparentNotify`, and the server's state through `XGetWindowAttributes()` and `XQueryTree()`.

B. Use the frame qubes-guid already knows: `validate_override_redirect()` returns 0 for a window with `local_frame_winid` set, and `process_xevent_reparent()` clears the flag of a window that gets framed. About 25 lines.

C. Ask the X server when the flag lands: after `handle_map()` has set the attribute, query the window's parent and clear the flag if it is not the root window. Run the same check on `ReparentNotify`. One function, two one-line call sites, 39 lines.

## Trade-offs

A decides one state in four ways and depends on `XNextRequest()` counting XCB requests.

B is the smallest and adds no round trip. But `local_frame_winid` is only as fresh as the last `ReparentNotify` qubes-guid has processed. In the lab run a build with the reparent-time clear alone left 27 of 105 race tries framed with the flag, and in 60 of 63 windows qubes-guid handled the qube's move before the clear. The validator rule would catch the 27, but not the window in which the qube's move comes first.

C costs one `XQueryTree()` round trip per override-redirect `MSG_MAP`; `handle_map()` already does one in `restack_windows()` for these windows. The order matters: xfwm4 reads the attributes and frames under one server grab and skips override-redirect windows, so once the flag is on the server it can't frame the window, and a frame made earlier is seen by the query. A window manager that frames without a grab (i3) can still frame the window after the check; the same function on `ReparentNotify` clears the flag then. Asking the server there, instead of trusting the event, keeps a queued `ReparentNotify` about an old frame from changing a window that has since been released.

Behavior change in B and C: a window that a qube unmaps and maps again with the flag before the window manager has released it maps managed. Normal menus and tooltips are created override-redirect and never framed.

Left out: sending the ICCCM synthetic `UnmapNotify` on `MSG_UNMAP`, and `_NET_FRAME_EXTENTS` staying on a released window (present on `main`); both are tracker notes.

## What the maintainers would prefer: C

- fd57b24 and 678d5bd (Marek) keep the override-redirect rules in `xside.c` where the flag is applied, and change the flag of a mapped window with unmap and map so the window manager notices: https://github.com/QubesOS/qubes-gui-daemon/commit/fd57b24, https://github.com/QubesOS/qubes-gui-daemon/commit/678d5bd. C follows both.
- c004e73 (Marek) added `local_frame_winid` for coordinate translation "for performance reasons", to avoid a query per event: https://github.com/QubesOS/qubes-gui-daemon/commit/c004e73. C queries only when a window asks for the flag.
- Marek asks for a test case for changes to these events (https://github.com/QubesOS/qubes-gui-daemon/pull/172); the runs below are that.
- Council rounds 2 and 3: GPT 6.3 Astra and Gemini 4 Neon chose the server query over A and B on the run's numbers.

## Tests

CI has no C tests: `make all BACKEND_VMM=xen` with `-Werror` in a Fedora 41 container and `black -l80 --check --diff qubesguidaemon`, on `main` and on the branch. Then RPMs from `rpm_spec/gui-daemon.spec.in`, installed on a KSM-free bare-metal Qubes OS 4.3.2 dom0 under its lock and reverted with `rpm -V` clean. A test program in a throwaway qube speaks the GUI protocol; dom0 reads the X server state after each try and takes full-screen screenshots.

| Build | Minimized case, 5 tries | Race, 105 tries, xfwm4 | Race, 105 tries, i3 |
|---|---|---|---|
| `main` | framed with the flag | framed with the flag | framed with the flag |
| map-time call only (evidence) | - | 0 expected | some expected |
| C | 0 | 0 | 0 |
| `main` again | as the first row | as the first row | - |

Must keep working, on `main` and on C, with the qube's real GUI agent: an xterm is framed and keeps its name; an override-redirect popup maps on the root window with the qubes-guid border; a released window maps again with the flag; a quick unmap and map with the flag (the behavior change); a very large override-redirect window loses the flag; a tray icon docks; minimize and restore; `xfwm4 --replace` keeps the xterm framed.

## Decision

Option C. Only `gui-daemon/xside.c` changes; one `xside:` commit replaces 63761e0 by force-push.
