# Maintainer statements used in the plan (copied from the issue threads, 14 Dec 2026)

## QubesOS/qubes-issues#6768 "Forbid qube windows from overlaying trusted menus" (open; labels C: gui-virtualization, P: default, ux, x11-specific)

Report (DemiMarie): "Currently, it is possible for a qube window with the override redirect property flag set to prevent the user from interacting with critical, trusted UI elements. [...] We should ensure that trusted menus cannot be covered by untrusted windows. [...] This subsumes the existing protection against overlaying the screensaver"

DemiMarie, 2021-07-13: "Current plan is to forbid app qube windows from overlaying GUI qube windows that are of state `_NET_WM_STATE_ABOVE ` or that are focused and of type `_NET_WM_STATE_FULLSCREEN`, as per the Extended Window Manager Hits specification."

marmarek, 2021-07-31: "Generally, I think it is a good idea, we do similar thing already to avoid popping above a screen locker."

## QubesOS/qubes-issues#7085 "Override redirect protection does not consider multiple windows" (open, security)

marmarek, 2021-11-28: "I don't want this check to be too complex, or too slow to compute... Maybe make the limit tighter (80%?) and/or add override-redirect windows number to the heuristic (10? 20?)."

## QubesOS/qubes-issues#4705 "Improve protection against application windows with the override redirect flag" (open, security)

marmarek, 2020-11-11: "I would very much welcome a patch that do any of the above, _and do not break legitimate applications_."

## QubesOS/qubes-issues#1166 (closed 2019; led to the dialog's keep-above request and its one-second focus guard)

marmarek, 2015-09-04: "Regarding confirmation dialog itself, we could introduce feature similar to Firefox download/open dialog - the window must have focus for at least _X_ time to have buttons enabled (where _X_ is for example 500ms or 1s). But this is significant degradation of user experience..."

## QubesOS/qubes-issues#881, marmarek, 2016-11-28, on issue references in commits

"if 'partially fixes' means 'more work to do in this repository, not done yet' - use something else (personally I add bare issue reference, without any prefix)"

## Stacked pull requests

QubesOS/qubes-core-qrexec#204 (HW42) was based on #203: the head of #203 (`7b7e4fe`) is an ancestor of the head of #204 (`4d62b9e`). marmarek merged #203 on 2025-05-09 (`006eece`) and #204 on 2025-05-20 (`6fd3696`). Checked with `git merge-base --is-ancestor` on the two PR heads.

## History of the code this plan touches (qubes-gui-daemon)

- 2607198 (2020-07-23, Pawel Marczewski): "Prevent VM notifications from appearing on top of xscreensaver" added `should_keep_on_top()` and `restack_windows()`.
- 2de2bd8 (2020-07-28, same author): "Handle destroyed windows in restack_windows": "For XGetWindowAttributes, we already call it a few times, mostly on root window. That case can still be fatal, so the error handler is conditional on resource ID."
- 3a59811 (2025-05-20, Ali Mirjamali): "Assure Popup Windows (override-redirect) open over parent", for QubesOS/qubes-issues#9935: added the `XRaiseWindow()` in `handle_map()`.
- qubes-core-admin-addon-whonix `qubeswhonix/__init__.py:197`: `vm.features["gui-events-max-delay"] = 100` for Whonix qubes, so their `qubes-guid` buffers X events for up to 100 ms (`events_max_delay` accepts up to 5000).
