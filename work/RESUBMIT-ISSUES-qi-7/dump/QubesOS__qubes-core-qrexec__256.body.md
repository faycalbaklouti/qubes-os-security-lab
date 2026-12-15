daemon: fix policy_pending bounds and signal cleanup [bug:low]

This fixes two `qrexec-daemon` bugs in its handling of pending policy calls (`policy_pending`):

- If the policy handler the daemon forks for a call is killed by a signal (SIGKILL, the OOM killer) before it answers, the calling qube never gets an answer and keeps waiting, and the slot is never freed. `reap_children()` skipped every child that didn't exit normally. It now also handles `WIFSIGNALED`: it sends `MSG_SERVICE_REFUSED` if the call is still pending and frees the slot. `connect_daemon_socket()` logs the signal instead of calling `waitpid` again and failing with `ECHILD`.
- When a dom0 client sends a `MSG_SERVICE_CONNECT` whose ident matches no pending call, the error line logs the ident of the slot after the last one in use instead of the ident it received. With all 256 slots in use, that slot is `policy_pending[256]`, one past the end of the array. The daemon now checks the ident with `validate_request_id_buf()`, compares it with `strcmp()` and logs the ident it received.

Both need something in dom0 (a killed dom0 process, or a client on the daemon's dom0-only socket), so no security impact is claimed. Regression tests are in `qrexec/tests/socket/daemon.py`.

Fixes QubesOS/qubes-issues#11399
Fixes QubesOS/qubes-issues#11331

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, Fedora 44 qubes): this commit on top of v4.3.15, built as the dom0 RPM, with a throwaway qube started under the PR `qrexec-daemon` next to one under the stock daemon. The hung call and the wrong log line were both shown live:

| Case | Stock | With this PR |
|---|---|---|
| Handler of a pending `ask` call killed with SIGKILL | caller still waiting after 60 s | `Request refused` after 4 s, signal logged |
| Unmatched `MSG_SERVICE_CONNECT` (ident `L3UNMATCHED`) | logs an unrelated slot's ident (`SOCKET196`) | logs `L3UNMATCHED` |

Later normal calls work in both. The read past the array was not reached live: dom0's grant limit stops pending `ask` calls at about 30, so the script asked for 256 calls but only 22 were pending in the stock run (the "all 256 slots in use" line in trace B is what the script attempted). That case is covered only by `test_policy_pending_full_unmatched_connect` here and by a [UBSan harness](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log) built around `qrexec-daemon.c`, which reports `index 256 out of bounds` on stock and passes with the fix. Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md

```text
# handler killed while the call waits for ask
stock: caller exit=124 after 60 s (124 = still waiting at 60 s)
PR:    caller exit=126 after 4 s
         out: Request refused
         qrexec-daemon.c:848:reap_children: Handler for connection SOCKET13 killed by signal 9
# MSG_SERVICE_CONNECT with unknown ident L3UNMATCHED
stock: Connection with ident SOCKET196 not requested or already handled
PR:    Connection with ident L3UNMATCHED not requested or already handled
```



Full traces of the end-to-end runs (verbatim; lab host names removed):

<details><summary>Before and after: SIGKILL of the policy handler while the call waits for ask</summary>

```text
== 2026-12-12T11:03:00Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
test.L3Ask * @tag:e2e-l3 @tag:e2e-l3 ask
e2e-l3-s256s: guivm=e2e-l3-gui daemon pid 798790 exe a6f5ca9908311597
e2e-l3-s256p: guivm=e2e-l3-gui daemon pid 792498 exe 099522ecbb4052fc
reference: stock daemon a6f5ca9908311597, PR build 099522ecbb4052fc

== A: a policy handler (forked by qrexec-daemon) is killed by SIGKILL while the call waits for 'ask'
e2e-l3-s256s: daemon 798790 children: 799019 799049 
killed handler 799019 at 11:03:28
killed handler 799049 at 11:03:28
caller exit=124 after 60 s (124 = still waiting at 60 s)
  daemon log: 
  later normal call: arglen=0 from=e2e-l3-s256s 2 exit=0 
e2e-l3-s256p: daemon 792498 children: 801033 801039 
killed handler 801033 at 11:04:29
killed handler 801039 at 11:04:29
caller exit=126 after 4 s (124 = still waiting at 60 s)
  out: Request refused
  daemon log: 2026-12-12 11:04:29.739 qrexec-daemon[792498]: qrexec-daemon.c:836:reap_children: Handler for connection SOCKET12 killed by signal 9, but the response (allow) was already sent 2026-12-12 11:04:29.744 qrexec-daemon[792498]: qrexec-daemon.c:848:reap_children: Handler for connection SOCKET13 killed by signal 9 
  later normal call: arglen=0 from=e2e-l3-s256p 2 exit=0 
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/traces/03-before-and-after-sigkill-of-the-policy-h.txt

</details>

<details><summary>Before and after: unmatched MSG_SERVICE_CONNECT from a local client</summary>

```text
== B: all 256 policy_pending slots in use, then a local client sends MSG_SERVICE_CONNECT with an unknown ident
started 256 calls
e2e-l3-s256s: pending handlers (children of the daemon): 22
sent MSG_SERVICE_CONNECT ident L3UNMATCHED; daemon closed: True
  daemon log: 2026-12-12 11:05:43.030 qrexec-daemon[798790]: qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET196 not requested or already handled
  daemon alive
started 256 calls
e2e-l3-s256p: pending handlers (children of the daemon): 1
sent MSG_SERVICE_CONNECT ident L3UNMATCHED; daemon closed: True
  daemon log: 2026-12-12 11:06:56.054 qrexec-daemon[792498]: qrexec-daemon.c:619:handle_cmdline_body_from_client: Connection with ident L3UNMATCHED not requested or already handled
  daemon alive
== done 2026-12-12T11:07:14Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/traces/04-before-and-after-unmatched-msg-service-c.txt

</details>

Written with AI assistance.
