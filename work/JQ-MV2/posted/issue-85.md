Title: Which checks do you want for malformed messages (size caps, start_connection errors, dom0 messages)? [feat:low]

#84 fixes the parsing bugs from #83 and rejects negative body sizes in `Msg_chan.recv`. The remaining items of #83 are design choices, so I'd like to ask before sending anything for them.

1. Upper bound on message size. `Msg_chan.recv` buffers whatever length the header announces, so a peer can make a unikernel wait for, and buffer, up to 2 GiB for one message. On QubesDB and GUI the peer is dom0 (or the GUI domain), which is trusted. On a qrexec data vchan the peer is another qube: the caller of a service the unikernel provides, or the service qube it called. Do you want a cap, and if so only for qrexec data (for example 65536 + header, in `Qrexec.Framing`), or for all three protocols through a `max_body_size` in the `FRAMING` signature checked in `recv`?

2. Errors in `start_connection`. It runs under `Lwt.async`, so an exception there (a short or unsupported `MSG_HELLO` from the service qube, a vchan setup failure) reaches `Lwt.async_exception_hook`, which by default ends the unikernel. `with_flow` already catches the server side with `Lwt.try_bind`, and since #45 `RExec` closes the connection on unknown messages instead of raising. Should `start_connection` do the same?

3. `Flow.read_line` line length. A line without `'\n'` is buffered without limit. Is that fine, or should `read_line` fail after some length (for example the maximum data chunk)?

4. Two smaller cases. `exec` doesn't check the length of `exec_params` or the port in it; only dom0's qrexec-daemon sends that message. A `DATA_EXIT_CODE` shorter than 4 bytes from a called service raises in `Client_flow.read`. Leave both as they are, or handle them (for the exit code, return `Eof` with a log)?

Items 2 to 4 come from reading the code; I haven't reproduced them live. Item 1 was seen live: with a 100,000-byte qrexec length or a 20 MiB GUI length, the unikernel waits for the rest of the message.

Written with AI assistance.
