Four parsing fixes from #83, one per commit:

- `Flow.read_line` returns the first line, then `""` on every later call. It now drops the newline it used to leave in the buffer.
- `Qubes.GUI` rejects every clipboard message from dom0 as invalid. gui-daemon sends no inner struct, so the decoder now treats the whole body as clipboard data. The decoder now logs only the length at debug level instead of a clipboard hexdump at warning level.
- `DB.recv` raises `Not_found` when a path fills all 64 bytes of the header field. It now uses the whole field. Only malformed messages do this: qubesdb-daemon NUL-terminates paths.
- Body lengths of 2^31 or more in QubesDB, GUI or qrexec headers decode as negative integers, triggering `Invalid_argument` in the stdlib. `Msg_chan.recv` now fails with `Failure "Msg_chan: invalid body size -1"` before reading the body. Only the error changes: with QubesDB the unikernel still stops.

Message size remains unbounded. #85 covers limits and the remaining #83 questions.

[collapsed: Testing and verification]

[collapsed: Before (main)]

[collapsed: After (this branch)]

[collapsed: Firewall built against this branch]

Fixes #83

Written with AI assistance: AI models found the bugs, wrote and reviewed the patch and this text, and ran the builds and tests on bare-metal Qubes OS 4.3.2, with no step done by hand.
