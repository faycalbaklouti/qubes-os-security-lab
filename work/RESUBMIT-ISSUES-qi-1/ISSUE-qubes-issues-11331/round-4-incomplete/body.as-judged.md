### Qubes OS release

R4.3 (`qubes-core-qrexec-dom0` 4.3.15-1)

### Brief summary

The qrexec daemon of a qube logs the wrong call identifier when a dom0 program sends it a connect message for a call that isn't pending. The log shows an old identifier or an empty one, taken from the slot just past the ones the daemon searched in its table of pending calls. With all 256 slots in use, the daemon reads past the end of the table. Only dom0 programs can send this message, so this isn't a security issue.

### Steps to reproduce

In dom0, with `sys-firewall` running:

1. Save this script as `connect.py`. The script sends the daemon a `MSG_SERVICE_CONNECT` with an identifier that no call is waiting for:

   ```python
   import socket, struct, sys
   s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec." + sys.argv[1])
   h = s.recv(8); t, n = struct.unpack("<II", h); ver = s.recv(n)
   s.sendall(struct.pack("<II", 0x300, 4) + ver)
   body = struct.pack("<II", 0, 0) + b"UNMATCHED\0"
   s.sendall(struct.pack("<II", 0x202, len(body)) + body)
   s.recv(64)  # returns when the daemon closes the connection
   ```

2. Run the script against the daemon of `sys-firewall`:

   ```sh
   python3 connect.py sys-firewall
   ```

3. Show the last matching line in that qube's log:

   ```sh
   grep 'not requested or already handled' /var/log/qubes/qrexec.sys-firewall.log | tail -n 1
   ```

### Expected behavior

The log names the identifier the daemon received: `Connection with ident UNMATCHED not requested or already handled`.

### Actual behavior

In my run, the log named an old identifier:

```text
2026-12-14 21:30:47.429 qrexec-daemon[9764]: qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET15 not requested or already handled
```

Going by the code, a slot that was never used is empty, so the line can also show no identifier.

### Additional information

Code: [the search and the error line at v4.3.15](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L603-L612). Only a UBSan build in [a test harness](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log#L205-L206) reported the read past the table. I didn't hold 256 calls pending on a live system.

Fix: QubesOS/qubes-core-qrexec#256, which adds a test with all 256 slots in use.

<details><summary>Stock qubes-core-qrexec-dom0 4.3.15 in dom0: the steps, run from a script as the normal dom0 user</summary>

```text
$ rpm -q qubes-core-qrexec-dom0
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
exit status: 0
$ cat connect.py
import socket, struct, sys
s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec." + sys.argv[1])
h = s.recv(8); t, n = struct.unpack("<II", h); ver = s.recv(n)
s.sendall(struct.pack("<II", 0x300, 4) + ver)
body = struct.pack("<II", 0, 0) + b"UNMATCHED\0"
s.sendall(struct.pack("<II", 0x202, len(body)) + body)
s.recv(64)  # returns when the daemon closes the connection
exit status: 0
$ python3 connect.py sys-firewall
exit status: 0
$ grep 'not requested or already handled' /var/log/qubes/qrexec.sys-firewall.log | tail -n 1
2026-12-14 21:30:47.429 qrexec-daemon[9764]: qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET15 not requested or already handled
exit status: 0
```

</details>

Raw log: [run.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11331__stock-4.3.15/run.txt), with [notes on the run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11331__stock-4.3.15/README.md).

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon and Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Argon).

Written with AI assistance.
