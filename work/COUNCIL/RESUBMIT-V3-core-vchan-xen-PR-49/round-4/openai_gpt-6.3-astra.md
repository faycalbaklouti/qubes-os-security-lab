BLOCKING: none

NON-BLOCKING:
- The smallest fix for #9717 is to share the event-channel status query, defer libxenctrl outside dom0 and stubdomains, and accept a denied status query when the ring still indicates a connection. | Keep all three parts. The recorded runs show why handling `EPERM` alone would leave privcmd descriptors open.
- `vchan/init.c:53-67` owns the initialization decision. Both constructors use it at lines 83 and 112. `vchan/io.c:72-111` owns the status query and lazy open. Its callers at lines 129 and 528 check different things: peer existence and local port state. | Keep both callers. The fallback is implemented once.
- `vchan/io.c:114-135` owns peer liveness. `vchan/init.c:238` and `vchan/io.c:216,254,399,521` consume that result during connection, watch registration, watch delivery, timeout and open checks. | Keep all five existing call sites. The repeated condition flagged by the checker duplicates neither the calculation nor the scheduling.
- Searched `vchan/`, `windows/` and `test/` for the status calls, handle opens, domain checks, descriptor access and existing fixtures. | Keep `libvchan__domctl_alive()`, `libxenvchan_fd_for_select()` and `EVTCHNSTAT_interdomain`. Neither manual test program supplies another status implementation. No tests changed or exercise only a guard.
- `vchan/io.c:70` says `-2` means neither device can be opened, but lines 84-86 return it immediately on an event-channel open failure. | Delete “neither device can be opened” in favor of “opening the required device fails”.
- `vchan/init.c:61-63` treats an unreadable capabilities file as unprivileged. `vchan/io.c:532-533` reports a connection on a denied status query. | Retain the documented limitations: dom0 without readable capabilities loses its death watch, and restricted guests without the ioctl can miss abrupt peer death. The recorded restricted runs p2, p3 and f4 demonstrate the latter. No public signature, polling interval, Windows implementation or existing test changes.
- `vchan/init.c:238-240,303-305` can now reach the existing synchronous client cleanup omission after a deferred open fails. The finish function returns `-1` without freeing `ctrl`. | Track the existing cleanup defect separately. Removing the new failure check would leave the client waiting.

CHOICE: n/a

VERDICT: ship
