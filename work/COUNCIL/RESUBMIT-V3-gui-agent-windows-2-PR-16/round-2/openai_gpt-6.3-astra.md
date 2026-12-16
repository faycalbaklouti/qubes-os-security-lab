BLOCKING: none

NON-BLOCKING:
- `gui-agent/vchan-handlers.c:210-214` | Keep the single bounds check immediately after reading the message. It fixes the out-of-bounds access before any keyboard state changes and does only that.
- `HandleKeypress()` owns validation. Line 210 is the sole filter, zero occurrences on base and one on head. `SynthesizeKeycode()` has one caller at line 244. | Keep validation here, as [omeg requested](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16). No duplicate computation or scheduling.
- Searched `gui-agent/` and `test/` for keycode validators, table declarations, synthesis callers and `ARRAYSIZE()` uses. Both tables have 256 entries (`gui-agent/xorg-keymap.h:26-27`). | Keep `ARRAYSIZE()`, `LogWarning()` and `ERROR_SUCCESS`. No existing keycode validator or applicable automated fixture.
- No hunks, branches or tests to delete. The Wine harness checks `SendInput` and handler outcomes, rather than merely detecting the guard. | Keep the existing coverage. No test changes in the diff.
- No existing operators, defaults or valid-input behaviour change. The new `>=` comparison preserves keycode 255 and rejects 256. | No further code changes.
- `commit-msg.txt:7-8` | Drop “Keycode 256 presses a wrong key.” The Wine trace records scancode `0x58` for that build, but an out-of-bounds read does not guarantee that result.

CHOICE: n/a

VERDICT: ship
