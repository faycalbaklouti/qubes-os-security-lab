# Maintainer statements used in the plan (copied from the issue threads, 14 and 15 Dec 2026)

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


## Added for round 4 (15 Dec 2026)

### QubesOS/qubes-issues#881 "Implement protection from GUI "DoS" attacks" (open; labels help wanted, C: gui-virtualization, P: major, security), https://github.com/QubesOS/qubes-issues/issues/881

Issue body (marmarek, migrated ticket): "**Note to any contributors who wish to work on this issue:** Please either ask for details or propose a design before starting serious work on this."

marmarek, 2016-11-11 (https://github.com/QubesOS/qubes-issues/issues/881, comment of 2016-11-11T12:09:35Z): "Having it in gui-daemon would work only when VM window is active - so VM could avoid this by hiding the window as @rustybird explained. So, better do it as xfce shortcut. Then KDE, i3, awesome, ...  As for the script itself, it may be in gui-daemon, or core-admin-linux."

ben-grande, 2026-11-03: "This issue could also be a meta-issue, where the issues you mentioned are blocking this one from completing. I will let Marek decide what he prefers."

### QubesOS/qubes-issues#6768, read through the API on 15 Dec 2026 (11:50 UTC copy of all comments; issue record again at about 22:35 UTC)

Ten comments: DemiMarie (2021-07-13, 2021-07-14, 2021-08-02, 2021-08-03), unman (2021-07-13), marmarek (two on 2021-07-31, one about fullscreen windows, one quoted above), andrewdavidwong (2021-07-31, educating users about fullscreen windows), ninavizz (2021-08-03, asking what a trusted menu is), ben-grande (2026-02-06, "Related: - https://github.com/qubesos/qubes-issues/issues/5721"). The issue record at 22:35 UTC: open, not locked, 10 comments, updated_at 2026-02-06T14:04:35Z, labels C: gui-virtualization, ux, P: default, x11-specific. No linked PR; GitHub search `org:QubesOS 6768 is:pr` returns 0 results.

### QubesOS/qubes-issues#5721 "Define region for ALL notifications that does not interfere with tray tool menus" (open, ux)

marmarek, 2020-03-14: "I'd leave it separate. In fact we can now implement it for dom0 notifications, and after #889 it should automatically work for VMs too." (UX overlap of notifications and tray menus; no security design.)