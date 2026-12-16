A unikernel reads only empty strings after the first line of a qrexec stream. GUI unikernels reject every clipboard paste from dom0. Two more bugs raise exceptions on malformed messages, so I'd rate them low priority. All four are on `main` (9196ab92):

1. `Flow.read_line` returns the first line, then `""` on every later call. It leaves the `'\n'` at the start of its buffer. Single reads, as in `qubes.SetDateTime`, work.
2. The GUI module rejects every `MSG_CLIPBOARD_DATA` from dom0. gui-daemon sends the clipboard bytes right after the message header (`gui-daemon/xside.c` in qubes-gui-daemon), but the decoder expects an extra inner header. 
3. The QubesDB client raises `Not_found` if the header's 64-byte path contains no NUL. qubesdb-daemon NUL-terminates paths.
4. If the decoded length is negative, `Msg_chan.recv` passes it to `String.sub`, raising `Invalid_argument("String.sub / Bytes.sub")`. QubesDB, GUI and qrexec share this path: https://github.com/mirage/mirage-qubes/blob/9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15/lib/msg_chan.ml

I don't think 3 and 4 are security issues. The QubesDB and GUI peers are dom0 or the GUI domain, and on a qrexec data vchan a bad length ends the connection or the unikernel, with no memory corruption. There is no workaround.

I propose three small fixes and a length check in #84. #85 covers open questions about size limits, error handling in `start_connection` and checks on dom0-only messages.

[collapsed: Lines from a test unikernel built against main, on bare-metal Qubes OS 4.3.2]

Written with AI assistance: AI models found the bugs, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
