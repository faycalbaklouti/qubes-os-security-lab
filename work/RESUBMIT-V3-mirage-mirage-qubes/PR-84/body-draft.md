Four small parsing fixes from #83, one per commit:

- `Flow.read_line` returns the first line, then `""` on every later call. It left the `'\n'` in the buffer, and now it drops it.
- A unikernel using `Qubes.GUI` never gets clipboard data from dom0, because every message is rejected as invalid. gui-daemon sends the clipboard bytes right after the header, with no inner struct, so the body is now the data. The decoder also logs only the length, at debug level, instead of a hexdump of the clipboard at warning level.
- `DB.recv` raises `Not_found` when a path fills all 64 bytes of the header field. It now uses the whole field. Only a malformed message hits this, since qubesdb-daemon NUL-terminates paths.
- A body length of 2^31 or more in a QubesDB, GUI or qrexec header decodes to a negative int, and the stdlib raises `Invalid_argument`. `Msg_chan.recv` now fails with `Failure "Msg_chan: invalid body size -1"` before reading the body. Only the error changes: with QubesDB the unikernel still stops.

This doesn't add an upper bound on message size. That and the other #83 items are open questions in #85.

Fixes #83

<details><summary><strong>Testing and verification</strong></summary>

I ran a small test unikernel on Qubes OS 4.3.2 (Xen 4.19.6), built once against `main` (9196ab9) and once against this branch. It talks QubesDB, GUI and qrexec over real vchan to a Fedora 44 qube that plays dom0's side. On `main` each of the four cases fails as described above. On this branch `read_line` returns every line up to EOF, the clipboard text arrives, the 64-byte path syncs, and a negative length fails with the new `Failure`. I also built qubes-mirage-firewall 1c582c8 against this branch, and as a ProxyVM it syncs rules, answers dom0's `qubes.SetDateTime` (which reads with `read_line`) and passes the client's ping, DNS, UDP and HTTP checks. The clipboard case only ran against the test peer, not a real gui-daemon. Logs and scripts: PROOF_URL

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
[mq84-db] got ACK ty=7 path=b'/live/after64'
Fatal error: exception Failure("Msg_chan: invalid body size -1")
```

</details>

<details><summary>Firewall built against this branch</summary>

```
[fw_regression_new] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1015ms
[fw_regression_new] dns_query: OK(ip=198.51.100.7)
[fw_regression_new] http_get: OK('SMR_OK!')
SetDateTime_rc=0
[INFO] [dispatcher] New firewall rules for 10.137.0.9
```

</details>
