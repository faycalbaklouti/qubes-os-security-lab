If `_NET_CURRENT_DESKTOP` points past `_NET_WORKAREA`, qubes-guid exits and all the qube's windows disappear. `update_work_area()` starts reading at the current desktop's entry. For an offset past the end, the X server returns BadValue, which `x11_error_handler()` treats as fatal. I don't know of a window manager that produces this state. 

Read from offset 0 through the current desktop's entry and use that entry. If the property is too short, the existing "Invalid _NET_WORKAREA property" path keeps the previous work area.

Ignoring BadValue in the global `x11_error_handler()` would hide errors from other requests. The failed read would still make qubes-guid exit.

At startup, qubes-guid has no previous work area, so I think it still exits if the property is too short.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11356

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
