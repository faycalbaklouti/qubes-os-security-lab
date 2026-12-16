BLOCKING: none

NON-BLOCKING:
- Commit 2, W9/S6: “so the window manager keeps the window in its frame when the VM unmaps it” combines the cause and consequence and uses “VM” outside a code reference. | Split the sentence: “XUnmapWindow() does nothing if the window manager has already unmapped a minimized window. When the qube unmaps it, the window manager keeps it in its frame.” Both original messages passed `style-check` without warnings.
- The plan names different commit IDs from the supplied patch. The review inputs contain no build logs or live results establishing that the tested tree matches these commits. | Record the final tree ID alongside the build and live results. Keep the planned before, after and reverted checks, including the override-redirect race and ordinary window operations. Accept either removal of `WM_STATE` or `WithdrawnState` as evidence of withdrawal. The repository has no C unit-test harness; see the repository guide §3 and [#172](https://github.com/QubesOS/qubes-gui-daemon/pull/172). ([xorg.freedesktop.org](https://xorg.freedesktop.org/archive/X11R7.7/doc/xorg-docs/icccm/icccm.html))

CHOICE: A for all three decisions. Use `XWithdrawWindow()` rather than constructing the event manually. It performs both operations required by ICCCM §4.1.4 and follows the existing `XIconifyWindow()` idiom. Keep the protocol comment because it explains why an ordinary unmap is insufficient. ([xorg.freedesktop.org](https://xorg.freedesktop.org/archive/X11R7.7/doc/libX11/libX11/libX11.html))

Keep the static handler beside `handle_map()`, with length validation in the dispatcher. Preserve the docked-window exception, mapping state and fullscreen cleanup exception. Leave the other unmap calls, invisible mode and pending-map bookkeeping alone. This follows [marmarek’s explicit request](https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4946180773) and the repository guide §2.

Keep the mechanical move and functional change separate so the behavioral difference is easy to inspect, consistent with [#187](https://github.com/QubesOS/qubes-gui-daemon/pull/187) and [#178](https://github.com/QubesOS/qubes-gui-daemon/pull/178). Retain the lowercase imperative `xside:` subjects, the first message’s scope statement and the second’s protocol rationale. Verification, proof links and disclosure belong in the PR description under D2.8. No PR body was supplied for D2.6 review.

VERDICT: ready after the non-blocking changes
