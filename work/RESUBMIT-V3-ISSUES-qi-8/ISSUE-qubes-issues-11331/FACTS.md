Issue: QubesOS/qubes-issues#11331, open, tag [bug:low] (kept). Labels C: core, P: minor, pr submitted. Minor bug report template. Our PR QubesOS/qubes-core-qrexec#256 (open) carries the fix (it also fixes #11399), so the issue stays short and points to it.
Title (new, symptom, no component prefix): qrexec-daemon logs the wrong ident for an unmatched connect message [bug:low]
Kind: not a security issue. The message arrives on the daemon's local socket /var/run/qubes/qrexec.<qube>, which only dom0 processes can reach.
Thread context (do not repeat, do not answer): HW42: "Please open separate issues for separate problems." (done: the second problem is #11399). ryrona2 said the texts were hard to follow. Two comments of ours. Nobody quoted the issue body. Drop the old "Split on 12 Dec" note at the top (D3.8).

Qubes OS release: R4.3, qubes-core-qrexec-dom0-4.3.15-1.fc41 (current); the same code is on main (af105736).
What the user sees: when qrexec-daemon gets a connect message whose ident matches no pending call, its error line names a different ident (one left over in its table of pending calls) instead of the one it received, so the log is misleading. With all 256 slots of that table in use, building the line reads one entry past the end of the table (shown only with UBSan, not on a live system).
Cause: the error line prints the ident of the table entry where the search stopped instead of the received one. Permalink: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L611
Steps to reproduce (dom0, as the normal dom0 user):
1. Save as connect.py:
import socket, struct, sys
s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec." + sys.argv[1])
h = s.recv(8); t, n = struct.unpack("<II", h); ver = s.recv(n)
s.sendall(struct.pack("<II", 0x300, 4) + ver)
body = struct.pack("<II", 0, 0) + b"UNMATCHED\0"
s.sendall(struct.pack("<II", 0x202, len(body)) + body)
s.recv(64)  # returns when the daemon closes the connection
2. python3 connect.py sys-firewall
3. grep 'not requested or already handled' /var/log/qubes/qrexec.sys-firewall.log | tail -n 1
Expected: Connection with ident UNMATCHED not requested or already handled
Actual (observation, stock 4.3.15): qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET15 not requested or already handled
Read past the table: holding 256 calls open isn't possible on a default dom0 (about 30, limited by dom0's grant allocation for the pending ask prompts); shown with a UBSan harness built around the real qrexec-daemon.c of R4.3: "qrexec-daemon.c:611:13: runtime error: index 256 out of bounds for type 'struct _policy_pending[256]'" at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d08b4e70e70ce016d394147f46375d355789beed/verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log#L206 ; #256 adds a socket test with all 256 slots in use.
Fix: QubesOS/qubes-core-qrexec#256 (also fixes #11399). With it the line names the received ident (shown live on the PR's proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md).
Proof page: PROOF_URL (this run, run.txt complete output).
Disclosure sentence facts: the AI found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; a person did not re-run the steps by hand.

Decisions after council round 1 (follow these):
- Title: qrexec-daemon logs the wrong ident when no pending call matches [bug:low]
- Summary opens with the consequence: the error line names a different call from the one the daemon rejected. Not-security sentence: only processes in dom0 can reach this socket.
- Qubes OS release: R4.3, qubes-core-qrexec-dom0-4.3.15-1.fc41 (same code on main).
- Steps: dom0, normal dom0 user, sys-firewall running.
- Expected: the line names UNMATCHED. Actual: it named SOCKET15 in this run (any ident other than UNMATCHED shows the bug).
- Read past the table: two sentences. Shown only with a UBSan harness built around the real qrexec-daemon.c of R4.3 (link the log line). It can't be reached live on a default dom0, which ran out of grants after about 30 pending ask prompts (PR proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md).
- One plain fold (title: Stock qrexec-daemon 4.3.15 in dom0), exactly these lines:
$ python3 connect.py sys-firewall
$ grep 'not requested or already handled' /var/log/qubes/qrexec.sys-firewall.log | tail -n 1
2026-12-14 21:30:47.429 qrexec-daemon[9764]: qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET15 not requested or already handled
  One sentence after it: complete output on PROOF_URL (keep the token literally).
- Fix #256 (also fixes #11399).
- End with the disclosure sentence.
