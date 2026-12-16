Which checks do you want before I tackle the rest of #83? #84 proposes fixes for the three parsing bugs from #83 (read_line, clipboard decoding, 64-byte QubesDB paths) and rejects negative body sizes in `Msg_chan.recv`. 

1. Should we cap message size? `Msg_chan.recv` reads whatever body length the header announces, so a peer can make the unikernel wait for, and buffer, up to 2 GiB for one message (the length is a 32-bit field; I didn't try that size). QubesDB talks to dom0, and the GUI peer is dom0 or the GUI domain, both trusted. A qrexec data vchan peer can be another qube calling the unikernel or providing a service it calls. Options: a cap for qrexec data only (for example 65536 plus the header, in `Qrexec.Framing`), a `max_body_size` in the `FRAMING` signature checked in `recv` for all three protocols, or none.

2. Should `start_connection` handle its own errors? It runs under `Lwt.async`, so an exception there (a short or unsupported `MSG_HELLO` from the service qube, or a vchan setup failure) goes to `Lwt.async_exception_hook`, which by default ends the unikernel. `with_flow` catches server errors with `Lwt.try_bind`. Since #45, `RExec` closes the connection on unknown messages instead of raising. Should `start_connection` do the same?

3. Should `Flow.read_line` have a maximum line length? A line without `'\n'` is buffered without limit. Unlike the message limit, a line limit must exceed one data chunk: #84's live test reads a valid 60,000-byte line across chunks.

4.  `exec` doesn't check the length of `exec_params` or the port in it, but only dom0's qrexec-daemon sends that message. A `DATA_EXIT_CODE` shorter than 4 bytes from a called service raises in `Client_flow.read`. Handle either case or leave both alone? For a short exit code, log it and return `Eof`?

I reproduced 1 and 3 on bare-metal Qubes OS 4.3.2 with a test unikernel and a peer qube over Xen vchan. With a 100,000-byte qrexec length or a 20 MiB GUI length, the receiver waited for the rest of the message, and an 80 KB line without a newline was buffered. I found 2 and 4 in the code but didn't reproduce them. Logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md.

<details><summary>Decisive lines from the live test</summary>

```
[mq84-gui] sent oversized GUI header (20 MiB)
unikernel_alive=YES
[mq84-rexec] sent hugeframe len=100000, data_is_open=1
unikernel_alive=YES
```

</details>

Written with AI assistance: AI models read the code, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
