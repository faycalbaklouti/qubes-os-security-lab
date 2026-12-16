BLOCKING:
- `lib/rExec.ml:112-119`, shrink the manual newline split | `split` at `lib/rExec.ml:17-22` already finds the delimiter and returns both substrings with the delimiter consumed. The new line duplicates its exact suffix calculation. | Match `split '\n' flow.stdin_buf`, retain the returned suffix and keep the existing refill branch.

NON-BLOCKING:
- The smallest fixes consume the newline, return the framed clipboard bytes, preserve a full-width database path and reject negative frame lengths before reading the body. | The diff covers those four cases, with redundant splitting and a separate logging change.
- `Flow.read_line` owns the buffered remainder at `lib/rExec.ml:119`; `decode_CLIPBOARD_DATA` owns clipboard decoding at `lib/gUI.ml:81-84`; `DB.recv` trims the path at `lib/dB.ml:58-59`; `Msg_chan.Make.recv` computes and checks the body size at `lib/msg_chan.ml:43-45`. | Keep the latter three operations in their current owners. No duplicate scheduling or per-protocol length checks.
- I searched the library and interfaces for delimiter splitting, path extraction, clipboard decoding, framing and test fixtures. `lib/formats.ml:865,872-877` already supports 64-byte paths. Its framing functions at lines 143, 784-785 and 883 supply the body size. | Keep the existing field accessors and shared framing check. No test fixture exists, and no tests were added, changed or written solely to exercise a guard.
- `lib/msg_chan.ml:44` changes the exception from `Invalid_argument` to `Failure`. The QubesDB listener still terminates, as `DECISION.md:28` acknowledges. | Keep the explicit rejection for the reported framing defect, but describe its effect as a diagnostic improvement, not recovery.
- `lib/gUI.ml:82` replaces the warning hexdump with a debug byte count. `pp_event` at line 40 still formats clipboard contents for `debug_window` at line 110. | Limit the logging claim to the decoder. No public signatures, defaults or existing operators change.

CHOICE: n/a
VERDICT: shrink
