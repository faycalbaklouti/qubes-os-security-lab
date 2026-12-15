BLOCKING: none

NON-BLOCKING:
- Smallest fix | Ignore out-of-range keycodes immediately after receiving the message, before any keyboard processing. The diff does only that, as [omeg requested](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283644424).
- Ownership | `HandleKeypress()` owns the incoming keycode. `gui-agent/vchan-handlers.c:210-214` is the only new filter: zero checks on base, one on head. It protects both lookups at lines 164 and 178.
- Reuse | I searched both trees and the protocol headers for keycode validators, bounds, `ARRAYSIZE()` and callers. `gui-agent/xorg-keymap.h:26-27` declares both tables with 256 entries. One `ARRAYSIZE()` check covers both. No existing validator or applicable test fixture.
- Deletions | None. The warning follows `HandleConfigure()` at `gui-agent/vchan-handlers.c:483-487`. No tests were added or changed, so none exercise only the guard.
- Scope | The new `>=` comparison rejects 256 and above. Those messages skip CapsLock synchronization, key synthesis and the SAS check. Keycodes 0–255 retain their previous behavior. No existing operators, defaults, protocol definitions or tests change.

CHOICE: n/a

VERDICT: ship
