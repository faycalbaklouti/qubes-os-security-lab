BLOCKING: none

NON-BLOCKING:
- The smallest fixes are to consume the newline, deliver the framed clipboard bytes, accept a full path field and reject negative lengths before slicing. The diff also changes clipboard logging. | Keep the logging change to avoid dumping paste contents at warning level.
- State ownership: `Flow.read_line` owns the buffered remainder (`lib/rExec.ml:111–119`), `decode_CLIPBOARD_DATA` owns event construction (`lib/gUI.ml:81–84`), `DB.recv` owns path trimming (`lib/dB.ml:58–59`), and `Msg_chan.Make.recv` owns body validation (`lib/msg_chan.ml:40–46`). | No duplicate computation, filtering or scheduling to remove.
- Searched for `split`, `String.index_opt`, `stdin_buf`, `body_size_from_header`, clipboard accessors and test fixtures. The existing `split` (`lib/rExec.ml:17–22`) handles delimiter removal. `read_exactly` (`lib/msg_chan.ml:26–38`) already extracts the framed body. `get_msg_header_path` (`lib/formats.ml:865`) extracts exactly 64 bytes. | Keep these existing helpers. No repository test fixture was found.
- No hunk, branch or test needs deletion. The negative-size guard changes the exception from `Invalid_argument` to `Failure`; it does not recover the connection. | Keep the diagnostic claim limited to that distinction. No tests were added, changed or removed.
- The response incorrectly describes `debug_window` as entirely opt-in. `GUI.connect` starts it automatically for window 0 (`lib/gUI.ml:160–163`), and `pp_event` formats clipboard contents at info level (`lib/gUI.ml:40,108–110`). | Keep the claim restricted to the decoder's warning. No public signatures, defaults or existing operators change.

CHOICE: n/a

VERDICT: ship
