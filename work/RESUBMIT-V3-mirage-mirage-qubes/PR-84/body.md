Four parsing fixes from #83, one per commit:

- `Flow.read_line` returns the first line, then `""` on every later call. It now drops the newline it used to leave in the buffer.
- `Qubes.GUI` rejects every clipboard message from dom0 as invalid. gui-daemon sends no inner struct, so the decoder now treats the whole body as clipboard data. The decoder now logs only the length at debug level instead of a clipboard hexdump at warning level.
- `DB.recv` raises `Not_found` when a path fills all 64 bytes of the header field. It now uses the whole field. Only malformed messages do this: qubesdb-daemon NUL-terminates paths.
- Body lengths of 2^31 or more in QubesDB, GUI or qrexec headers decode as negative integers, triggering `Invalid_argument` in the stdlib. `Msg_chan.recv` now fails with `Failure "Msg_chan: invalid body size -1"` before reading the body. Only the error changes: with QubesDB the unikernel still stops.

Message size remains unbounded. #85 covers limits and the remaining #83 questions.

<details><summary><strong>Testing and verification</strong></summary>

I ran a small test unikernel on Qubes OS 4.3.2 (Xen 4.19.6), built against `main` (9196ab9) and this branch. It talks QubesDB, GUI and qrexec over real vchan to a Fedora 44 qube that plays dom0's side. All four cases fail on `main`. On this branch `read_line` returns every line up to EOF, the clipboard text arrives, the 64-byte path syncs, and a negative length fails with the new `Failure`. I built qubes-mirage-firewall 1c582c8 against both revisions. As a ProxyVM both builds sync rules, answer dom0's `qubes.SetDateTime` (which reads with `read_line`) and pass the client's ping, DNS, UDP and HTTP checks. Only the test peer handled clipboard data, not a real gui-daemon. Logs, scripts and build hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/mirage__mirage-qubes__84-rework/README.md

</details>

<details><summary>Before (main)</summary>

```
[unikernel] [MQ84-REXEC] read_line #0 -> len=5 preview="alpha"
[unikernel] [MQ84-REXEC] read_line #1 -> len=0 preview=""
[application] Got invalid CLIPBOARD_DATA msg from dom0
[unikernel] [MQ84-DB] failed: Not_found
Fatal error: exception Invalid_argument("String.sub / Bytes.sub")
```

</details>

<details><summary>After (this branch)</summary>

```
[unikernel] [MQ84-REXEC] read_line #1 -> len=4 preview="beta"
[unikernel] [MQ84-REXEC] read_line #2 -> len=60000 preview="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA..."
[unikernel] [MQ84-REXEC] read_line #3 -> EOF
[qubes.gui] debug_window [0]: Clipboard_data: "hello-qubes-clipboard"
[mq84-db] got ACK ty=7 path=b'/live/after64'
Fatal error: exception Failure("Msg_chan: invalid body size -1")
```

</details>

<details><summary>Firewall built against this branch</summary>

```
[fw_regression_new] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1018ms
[fw_regression_new] dns_query: OK(ip=198.51.100.7)
[fw_regression_new] udp_echo: OK(b'ECHO:good-udp')
[fw_regression_new] http_get: OK('SMR_OK!')
[INFO] [dispatcher] New firewall rules for 10.137.0.24
[INFO] [command] TODO: set time to "2026-12-12 10:45:00"
```

</details>

Fixes #83

Written with AI assistance: AI models found the bugs, wrote and reviewed the patch and this text, and ran the builds and tests on bare-metal Qubes OS 4.3.2, with no step done by hand.
