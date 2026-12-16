Title: kloakwl: initial Wayland connect failure exits child instead of sending CTP_PACKET_WAYLAND_LOST
URL: https://github.com/Whonix/kloak/issues/35

## Summary (MEDIUM -- defeats a configured feature; couples with the busy-loop)

The most common Wayland startup failure -- `wl_display_connect_to_fd()` failing because no
compositor is listening (src/kloakwl.c:1068-1075) -- calls `exit(1)` **without** sending
`CTP_PACKET_WAYLAND_LOST`. The parent sees `POLLHUP` and exits with "Child aborted during
early init!". So `KLOAK_EXIT_ON_WL_CONNECT_FAILURE` unset (the graceful "stay ungrabbed,
await escape combo" mode) has no effect for the common case; only the rarer
`wl_display_get_registry` failure reaches the graceful path.

## Trigger
`KLOAK_EXIT_ON_WL_CONNECT_FAILURE` unset, `WAYLAND_DISPLAY` pointing at a missing socket ->
`ENOENT` -> child `exit(1)` -> parent terminates instead of staying up.

## Fix direction
Send `CTP_PACKET_WAYLAND_LOST` and `exit(0)` here, as `applayer_wayland_init` already does.
If applied, also apply the `ev_fds[2]` poll fix (companion busy-loop issue) or the parent
will spin.

---
Found in an AI-assisted re-review of the `arraybolt3/trixie` reimplementation (the review requested in Whonix/kloak#24), verified by hand against the current source. Disclosure: AI-assisted.
