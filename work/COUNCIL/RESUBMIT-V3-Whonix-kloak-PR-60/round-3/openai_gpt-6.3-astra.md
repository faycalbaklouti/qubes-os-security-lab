BLOCKING: none

NON-BLOCKING:
- The smallest fix is to reject unsafe values in both existing candidate filters before selection. The diff does that, but also narrows which names qualify. | Keep both filters. Removing either leaves one unvalidated value in the environment file.
- `scan()` owns candidate selection in `usr/libexec/kloak/find_wl_compositor:164`. It filters runtime directories at line 288 and socket names at lines 304–306. | Neither check duplicates the other. No scheduling change.
- I searched the checkout for `XDG_RUNTIME_DIR`, `WAYLAND_DISPLAY`, `EnvironmentFile`, `re.fullmatch` and test fixtures. `wlsortmorph()` at lines 92–118 sorts unfamiliar names last rather than rejecting them. `open_wl_sock()` in `src/kloakwl.c:1070` already rejects relative runtime directories. | Neither helper validates both values for the environment file. No reusable validator or matching test fixture surfaced.
- The new expressions also exclude `/`, bare `wayland-`, non-ASCII names and names containing otherwise harmless punctuation such as `wayland-seat@1`. | Recognize this compatibility restriction. Sorting, PID matching, retry defaults and output assignments remain unchanged.
- No additional branches or tests appear in the diff. | Delete neither hunk. No guard-only tests or existing test changes to remove.

CHOICE: n/a

VERDICT: ship
