#84 fixes the parsing bugs from #83 and rejects negative body sizes in `Msg_chan.recv`. The rest of #83 are design choices, so I'd like to ask before sending anything:

1. Upper bound on message size. `Msg_chan.recv` buffers whatever length the header announces, up to 2 GiB. For QubesDB and GUI the peer is dom0 (or the GUI domain), which is trusted; on a qrexec data vchan it is another qube. Do you want a cap only for qrexec data (for example 65536 + header, in `Qrexec.Framing`), or for all three protocols through a `max_body_size` in `FRAMING`?

2. Errors in `start_connection`. It runs under `Lwt.async`, so an exception there (a short `MSG_HELLO` from the service qube, a vchan setup failure) ends the unikernel by default. `with_flow` already catches the server side, and since #45 `RExec` closes the connection on unknown messages. Should `start_connection` do the same?

3. `Flow.read_line` buffers a line without `'\n'` without limit. Should it fail after some length, such as the maximum data chunk?

4. `exec` doesn't check the length of `exec_params` (only dom0's qrexec-daemon sends it), and a `DATA_EXIT_CODE` shorter than 4 bytes from a called service raises in `Client_flow.read`. Leave both, or handle them?

Only item 1 was seen live: with a 100,000-byte qrexec length or a 20 MiB GUI length, the unikernel waits for the rest of the message (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md). Items 2 to 4 come from reading the code.

Written with AI assistance.
