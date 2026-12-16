# FACTS: mirage/mirage-qubes#84 (bug:low)

Audience: the mirage-qubes maintainers (hannesm, palainp, reynir). Their PR descriptions are empty or one to three plain sentences; reasons live in the commit messages. Keep the visible text short.

## Symptom (who, when)
- A qrexec service in a Mirage unikernel that reads its input line by line with `Flow.read_line` gets the first line, then `""` on every later call, forever. (`qubes-mirage-firewall`'s `qubes.SetDateTime` handler reads one line, so it isn't affected.)
- A unikernel using `Qubes.GUI` never receives clipboard data from dom0: every `MSG_CLIPBOARD_DATA` is logged as "Got invalid CLIPBOARD_DATA msg from dom0" and dropped.
- `DB.recv` raises `Not_found` on a QubesDB message whose path fills all 64 bytes of the header field. Only a malformed message reaches this: qubesdb-daemon NUL-terminates the paths it sends.
- A body length of 2^31 or more in a QubesDB, GUI or qrexec header decodes to a negative int and raises `Invalid_argument("String.sub / Bytes.sub")` from the stdlib.

## Cause and change, one per commit
1. `read_line` kept the `'\n'` at the start of `stdin_buf`, so the next call found it at index 0. Now it splits the buffer with the module's existing `split` helper, which drops the newline.
2. gui-daemon sends the clipboard bytes right after the message header, with `untrusted_len` set to their length (qubes-gui-daemon `gui-daemon/xside.c`). There is no inner `window_id`/`len` struct, but the decoder looked for one. Now the message body is the clipboard data. The same commit makes the decoder log only the length at debug level, instead of a hexdump of the clipboard contents at warning level. (`debug_window`, which `GUI.connect` starts for window 0, still prints each event at info level, now including the clipboard text; that is unchanged and not claimed otherwise.)
3. `DB.recv` cut the path at the first NUL; now it uses the whole field when there is none.
4. `Msg_chan.recv`, where every QubesDB, GUI and qrexec message is read, now fails with `Failure "Msg_chan: invalid body size -1"` before reading the body, as it already fails on a vchan read error. This only changes the error: with a negative QubesDB length the unikernel still stops, because its QubesDB connection fails.

## Scope
- Fixes #83: items 1, 5, 6 and 7 are these commits; items 2-4 (upper bounds on message size, `start_connection` errors, a short `DATA_EXIT_CODE`) are design questions asked in #85, together with a limit on line length.
- No upper bounds on message size: lengths of 100,000 bytes (QubesDB, qrexec) or 20 MiB (GUI) behave as on `main`.
- No tests added: the repository has no test suite.

## Verification (bold Testing and verification fold, 3-5 sentences)
- Where: bare-metal Qubes OS 4.3.2, Xen 4.19.6, `qubes-db-dom0-4.3.3`, `qubes-core-qrexec-dom0-4.3.15`.
- How: a small test unikernel built against `main` (9196ab9) and against this branch talks Qubes.DB, Qubes.GUI and Qubes.RExec over real Xen vchan to a throwaway Fedora 44 qube that plays dom0's side with libvchan from Python.
- Before/after: read_line `alpha` then `""` until the test stops it / `alpha`, `beta`, a 60,000-byte line split across chunks, then EOF; clipboard "Got invalid CLIPBOARD_DATA msg from dom0" / `Clipboard_data: "hello-qubes-clipboard"`; 64-byte path `Not_found` / key synced and a later write ACKed; negative lengths `Invalid_argument("String.sub / Bytes.sub")` / `Failure("Msg_chan: invalid body size -1")` (and -5 for GUI).
- Regression: `qubes-mirage-firewall` 1c582c8 built against this branch runs as a ProxyVM like the `main` build: QubesDB rules sync, dom0's `qubes.SetDateTime` call works (it reads through `Flow.read_line`), and the client's ping, DNS, UDP and HTTP work.
- Caveat: after a qrexec length of 100,000, the test peer's follow-up ping on a new vchan sometimes fails with `libvchan_write returned -1`, on both builds; this branch doesn't touch that path.
- Proof page with all logs and scripts: PROOF_URL

## Decisive lines (plain folds, one per run)
Before (`main`):
```
[unikernel] [MQ84-REXEC] read_line #0 -> len=5 preview="alpha"
[unikernel] [MQ84-REXEC] read_line #1 -> len=0 preview=""
[application] Got invalid CLIPBOARD_DATA msg from dom0
[unikernel] [MQ84-DB] failed: Not_found
Fatal error: exception Invalid_argument("String.sub / Bytes.sub")
```
After (this branch):
```
[unikernel] [MQ84-REXEC] read_line #1 -> len=4 preview="beta"
[unikernel] [MQ84-REXEC] read_line #2 -> len=60000 preview="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA..."
[unikernel] [MQ84-REXEC] read_line #3 -> EOF
[mq84-db] got ACK ty=7 path=b'/live/after64'
Fatal error: exception Failure("Msg_chan: invalid body size -1")
```
Regression, firewall built against this branch:
```
[fw_regression_new] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1015ms
[fw_regression_new] dns_query: OK(ip=198.51.100.7)
[fw_regression_new] http_get: OK('SMR_OK!')
SetDateTime_rc=0
[INFO] [dispatcher] New firewall rules for 10.137.0.9
```

## Trailer
`Fixes #83`, then the disclosure sentence (added by the lane, not the writer).
