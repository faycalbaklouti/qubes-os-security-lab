BLOCKING: none

NON-BLOCKING:
- The smallest fix is to bound and terminate the first URL line, then reject disallowed schemes and unsafe characters before dispatch. The diff also corrects the failure status. | Keep both changes.
- `wWinMain` owns the request in `src/qubes-rpc-services/open-url/open-url.c:27`. Lines 39 and 43 use the same buffer capacity; lines 46–56 determine and terminate the first line; lines 63–74 check the scheme and characters. | No duplicate parser, filter or scheduling logic to remove.
- I searched `src/` for URL validators, line readers, `QioReadUntilEof`, `_strnicmp`, `memchr`, `4096` and `win_perror`. The existing read and error helpers are reused. `get-image-rgba.c:52–76` trims trailing whitespace, which differs from first-line parsing. | Keep the local validation and the error helper requested in [PR #20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20).
- The shape checker reported zero failures and one size warning on tree `8e31a0db68ea83db4edcb7db0c7487eb33b067a0`. The 39 changed lines cover framing, termination, validation and error reporting. | Delete no hunks or branches. The repository has no unit-test fixtures, and the diff adds or changes no tests, including guard-only tests.
- Lines 46–74 accept mixed-case schemes, ignore subsequent lines and reject oversized requests rather than truncating them. Line 81 returns `ERROR_GEN_FAILURE` when dispatch fails with a zero error code. | Keep these explicit behavior changes. The 4096-byte URL limit, shell failure comparison and default handler remain unchanged. This was a source review; I did not run Windows tests.

CHOICE: n/a

VERDICT: ship
