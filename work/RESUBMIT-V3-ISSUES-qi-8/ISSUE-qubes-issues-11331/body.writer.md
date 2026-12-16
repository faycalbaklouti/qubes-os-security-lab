qrexec-daemon logs the wrong ident when no pending call matches [bug:low]

### Qubes OS release

R4.3, qubes-core-qrexec-dom0-4.3.15-1.fc41 (same code on main).

### Brief summary

When qrexec-daemon rejects a connect message that matches no pending call, its error line names a different call from the one it rejected. The ident it prints is one left over in its table of pending calls, so the log is misleading. This is not a security issue, because only processes in dom0 can reach the daemon's socket.

### Steps to reproduce

In dom0, as the normal dom0 user, with sys-firewall running:

1. Save the script:
```
cat > connect.py <<'EOF'
import socket, struct, sys
s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec." + sys.argv[1])
h = s.recv(8); t, n = struct.unpack("<II", h); ver = s.recv(n)
s.sendall(struct.pack("<II", 0x300, 4) + ver)
body = struct.pack("<II", 0, 0) + b"UNMATCHED\0"
s.sendall(struct.pack("<II", 0x202, len(body)) + body)
s.recv(64)  # returns when the daemon closes the connection
EOF
```
2. `python3 connect.py sys-firewall`
3. `grep 'not requested or already handled' /var/log/qubes/qrexec.sys-firewall.log | tail -n 1`

### Expected behavior

The line names UNMATCHED: `Connection with ident UNMATCHED not requested or already handled`

### Actual behavior

The line named SOCKET15 in my run, and any ident other than UNMATCHED shows the bug.

<details><summary>Stock qrexec-daemon 4.3.15 in dom0</summary>

```
$ python3 connect.py sys-firewall
$ grep 'not requested or already handled' /var/log/qubes/qrexec.sys-firewall.log | tail -n 1
2026-12-14 21:30:47.429 qrexec-daemon[9764]: qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET15 not requested or already handled
```

</details>

Complete output on PROOF_URL.

### Additional information

The line prints the ident of the table entry where the search stopped, not the ident it received ([qrexec-daemon.c#L611](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L611)).

With all 256 slots of the table in use, building the line also reads one entry past the end of the table. I showed this only with a UBSan harness built around the real qrexec-daemon.c of R4.3 ([log line](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d08b4e70e70ce016d394147f46375d355789beed/verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log#L206)). It can't be reached live on a default dom0, which ran out of grants after about 30 pending ask prompts ([PR proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md)).

Fix: QubesOS/qubes-core-qrexec#256 (also fixes #11399). With it, the line names the ident the daemon received.

An AI found this bug, ran the steps on Qubes OS 4.3.2 and wrote this text. A person did not re-run the steps by hand.
