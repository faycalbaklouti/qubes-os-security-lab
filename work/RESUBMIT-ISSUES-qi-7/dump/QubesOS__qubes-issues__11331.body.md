qrexec-daemon: unmatched MSG_SERVICE_CONNECT logs the wrong ident and can read past policy_pending [bug:low]

> Split on 12 Dec: the second problem that was here (a call waits forever when its policy handler is killed by a signal) is now #11399. This issue now covers only the unmatched `MSG_SERVICE_CONNECT`.

### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1.fc41`). The code is the same on `main` (`af10573692`).

### Brief summary

When `qrexec-daemon` gets a `MSG_SERVICE_CONNECT` whose ident matches no pending call, the error message shows the ident of the slot after the last one in use instead of the ident it received (`handle_cmdline_body_from_client()`, `daemon/qrexec-daemon.c:611`, logs `policy_pending[i].params.ident` instead of `buf`). Usually that only makes the log wrong. When all 256 `policy_pending` slots are in use, that slot is `policy_pending[256]`, one past the end of the array, so the daemon reads out of bounds.

This message arrives on the daemon's local socket `/var/run/qubes/qrexec.<qube>`, which only dom0 processes can reach, so no security impact is claimed.

### Steps to reproduce

1. Leave a few calls from a qube (here `work`) waiting at an `ask` prompt, so some `policy_pending` slots are in use (for example the `test.Ask` rule from #11399 and `qrexec-client-vm personal test.Ask &` run a few times in `work`).
2. In dom0, save this as `connect.py` and run `python3 connect.py work`. It sends a `MSG_SERVICE_CONNECT` with an ident no call is waiting for:

   ```python
   import socket, struct, sys
   s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec." + sys.argv[1])
   h = s.recv(8); t, n = struct.unpack("<II", h); ver = s.recv(n)
   s.sendall(struct.pack("<II", 0x300, 4) + ver)
   body = struct.pack("<II", 0, 0) + b"L3UNMATCHED\0"
   s.sendall(struct.pack("<II", 0x202, len(body)) + body)
   s.recv(64)  # returns when the daemon closes the connection
   ```

3. `grep 'not requested or already handled' /var/log/qubes/qrexec.work.log`

### Expected behavior

The log names the ident that was received: `Connection with ident L3UNMATCHED not requested or already handled`.

### Actual behavior

The log names an unrelated slot: `Connection with ident SOCKET196 not requested or already handled`. With all 256 slots in use, building this line reads `policy_pending[256]`, one past the end of the array (seen only under UBSan, see below).

### Additional information

The wrong log line was seen live on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), stock daemon next to a build with QubesOS/qubes-core-qrexec#256, with 22 calls pending:

```text
stock: qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET196 not requested or already handled
PR:    qrexec-daemon.c:619:handle_cmdline_body_from_client: Connection with ident L3UNMATCHED not requested or already handled
```

The read past the array was not reached on a live system. Holding 256 calls open doesn't work on a default dom0: each pending `ask` holds a dom0-to-GuiVM connection, and dom0's `xen_gntalloc` limit stops this at about 30. It was shown only with a UBSan harness built around the real `qrexec-daemon.c` from `main`, in a Fedora 41 container, and #256 adds a socket test that runs the daemon with all 256 slots in use (`test_policy_pending_full_unmatched_connect`):

```text
qrexec-daemon.c:611:13: runtime error: index 256 out of bounds for type 'struct _policy_pending[256]'
[case1_bss_oob_read_full_table] FAIL (exited=1 code=98 sig=0)
```

With the fix, the same case passes:

```text
qrexec-daemon.c:633:handle_cmdline_body_from_client: Connection with ident SOCKET999 not requested or already handled
[case1_bss_oob_read_full_table] PASS (exited=1 code=0 sig=0)
```

Live run (script, raw output, build details): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md

Full harness log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log

Fix: QubesOS/qubes-core-qrexec#256 (it also fixes #11399).

Written with AI assistance.
