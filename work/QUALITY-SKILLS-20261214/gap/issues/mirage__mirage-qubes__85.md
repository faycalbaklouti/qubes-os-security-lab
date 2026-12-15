Target: https://github.com/mirage/mirage-qubes/issues/85 (no comments; checked 14 Dec 2026)
Current visible words: 326. Proposed: see the count in GAP-REPORT.md.
What changes: it stays a list of questions, which is the issue-first route palainp asked for, but each question is cut to the decision the maintainer has to make. One factual slip in the old item 4 is avoided: only `exec_params` comes from dom0, while the short `DATA_EXIT_CODE` comes from a called service.

--- TITLE ---
Which limits do you want for malformed peer messages? [feat:low]

--- BODY ---
#84 fixes the parsing bugs from #83. The rest of #83 are design choices, so I'd like to ask before sending anything for them:

1. Message size. `Msg_chan.recv` buffers whatever length the header announces, up to 2 GiB. On QubesDB and GUI the peer is dom0 or the GUI domain; on a qrexec data vchan it is another qube. Do you want a cap, and if so only for qrexec data (for example 65536 plus the header, in `Qrexec.Framing`) or for all three protocols (a `max_body_size` in `FRAMING`)?
2. Errors in `start_connection`. It runs under `Lwt.async`, so an exception there (a short `MSG_HELLO`, a vchan setup failure) ends the unikernel through `Lwt.async_exception_hook`. Should it catch them the way `with_flow` does?
3. `Flow.read_line`. A line without `'\n'` is buffered without limit. Is that fine, or should it fail after some length?
4. Two smaller cases. `exec` doesn't check the length of `exec_params` (only dom0's qrexec-daemon sends that message), and a `DATA_EXIT_CODE` shorter than 4 bytes from a called service raises in `Client_flow.read`. Leave both as they are, or handle them?

Only item 1 was seen live: with a 100,000-byte qrexec length or a 20 MiB GUI length, the unikernel waits for the rest of the message. Items 2 to 4 come from reading the code.

Written with AI assistance.
