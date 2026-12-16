Title: kloak: 100% CPU busy-loop after CTP_PACKET_WAYLAND_LOST (POLLHUP never cleared)
URL: https://github.com/Whonix/kloak/issues/34

## Summary (MEDIUM -- CPU-exhaustion DoS)

When the child reports `CTP_PACKET_WAYLAND_LOST` and `KLOAK_EXIT_ON_WL_CONNECT_FAILURE`
is unset (default), the parent sets `wl_connect_success = false` (src/kloak.c:1152) and
keeps running so the escape combo still works. The child then `exit(0)`s, so the
child->parent pipe (`ev_fds[2]`) reports `POLLHUP` permanently.

The main loop always polls all three fds, but the entire `ev_fds[2]` handler -- including
the `POLLHUP -> exit(0)` and the `revents` reset -- is inside `if (wl_connect_success)`
(src/kloak.c:1396). With `wl_connect_success == false` the POLLHUP is never read or
cleared, so `poll()` returns instantly every iteration and the loop spins at 100% CPU
(the `timeout == -1` can never block).

## Fix direction
In the `wl_connect_success == false` state, stop polling `ev_fds[2]` (set `fd = -1`) or
handle/clear its `revents` unconditionally.

(Distinct from the persistent-Wayland-error busy-spin already fixed earlier in #24.)

---
Found in an AI-assisted re-review of the `arraybolt3/trixie` reimplementation (the review requested in Whonix/kloak#24), verified by hand against the current source. Disclosure: AI-assisted.
