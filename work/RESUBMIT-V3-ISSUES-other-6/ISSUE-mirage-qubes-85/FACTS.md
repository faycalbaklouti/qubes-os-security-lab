# FACTS: mirage/mirage-qubes#85 (feat:low) - a design question to the maintainers

- Purpose: ask the maintainers which checks they want for malformed messages before sending any code. Lead with that decision. Nobody has answered yet. Keep the four questions, in this order, as a plain numbered list of direct questions, no headings.
- Context: our open PR #84 proposes fixes for three parsing bugs from #83 (read_line, clipboard decoding, 64-byte QubesDB paths) and rejects negative body sizes in `Msg_chan.recv`. The other items of #83 are design choices, asked here.
- Question 1, upper bound on message size: `Msg_chan.recv` reads whatever body length the header announces, so a peer can make a unikernel wait for, and buffer, up to 2 GiB for one message (the length is a 32-bit field; no 2 GiB allocation was shown). QubesDB talks to dom0; the GUI peer is dom0 or the GUI domain, both trusted. A qrexec data vchan peer can be another qube: the caller of a service the unikernel provides, or the service qube it called. Choices: a cap only for qrexec data (for example 65536 plus the header, in `Qrexec.Framing`), or for all three protocols through a `max_body_size` in the `FRAMING` signature checked in `recv`, or none.
- Question 2, errors in `start_connection`: it runs under `Lwt.async`, so an exception there (a short or unsupported `MSG_HELLO` from the service qube, a vchan setup failure) goes to `Lwt.async_exception_hook`, which by default ends the unikernel. `with_flow` already catches the server side with `Lwt.try_bind`, and since #45 `RExec` closes the connection on unknown messages instead of raising. Should `start_connection` handle errors the same way? (#45 is a precedent, not a decision about this case.)
- Question 3, `Flow.read_line` line length: a line without `'\n'` is buffered without limit. Is that fine, or should `read_line` fail after some length? This needs its own answer apart from question 1: #84's live test reads a valid 60,000-byte line split across chunks, so a limit of one data chunk would reject valid lines.
- Question 4, two smaller cases, each answered on its own: `exec` doesn't check the length of `exec_params` or the port in it, and only dom0's qrexec-daemon sends that message. A `DATA_EXIT_CODE` shorter than 4 bytes from a called service raises in `Client_flow.read`. Leave each as it is, or handle it (for the exit code, return `Eof` with a log)?
- Evidence status: questions 1 and 3 were seen in a live test on bare-metal Qubes OS 4.3.2 (a test unikernel talking over real Xen vchan to a qube playing the other side): with a 100,000-byte qrexec length or a 20 MiB GUI length, the receiver waited for the rest of the message; an 80 KB line without a newline was buffered. Questions 2 and 4 come from reading the code; not reproduced live.
- Decisive lines (verbatim, raw/out/base/ of the proof folder; gui_oversize.txt, rexec_hugeframe-run1.txt, rexec_longline.txt):
  ```
  [mq84-gui] sent oversized GUI header (20 MiB)
  unikernel_alive=YES
  [mq84-rexec] sent hugeframe len=100000, data_is_open=1
  unikernel_alive=YES
  ```
  The results table of the proof README has the row "QubesDB 100,000, GUI 20 MiB, qrexec 100,000 lengths; 80 KB line without newline | same as this branch | waits / buffers as on main".
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md
- Kind feat:low; no security claim.
- Disclosure (last line, exactly): Written with AI assistance: AI models read the code, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
