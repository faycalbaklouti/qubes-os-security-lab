BLOCKING:
- `run-tests:13` | A failed `check-connect-udp` is masked by the subsequent Python suite. I simulated a Rust check returning 2 with successful Python commands; the runner returned 0. | Keep both suites, but remove the unconditional continuation after a failed Rust check.
- `doc/vm-tools/qvm-connect-udp.rst:93–94`, `qubes-rpc/connect-udp/src/lib.rs:7–8`, commit 1 message | The promise that IDs are never reused within a call contradicts `qvm-connect-udp.rs:106–111`. The counter wraps and skips only zero and currently allocated IDs. The test at `qvm-connect-udp.rs:399–405` confirms that narrower guarantee. | Delete the absolute non-reuse and late-reply guarantees. Keep the description of how replies for absent associations are dropped.

NON-BLOCKING:
- Commit split | Keep the feature, packaging and build dependencies together, followed by the tests and their packaging. I verified that `68b001c4` and `47c7d183` have identical trees (`e3fc0db6`). The supplied logs record 35 Python tests passing on commit 1, then 61 Python and 29 Rust tests passing on commit 2. Both passed ShellCheck. The first log does not independently establish a successful Rust build because the runner can mask build failures.
- State ownership | `qvm-connect-udp.rs:88–142` owns sender admission, activity and expiry. Lines 178–180 and 233–234 emit closures for eviction and expiry respectively; lines 198–217 schedule the single expiry timer. `connect-udp-service.rs:120–159` owns the corresponding sockets. Keep these distinct responsibilities.
- Duplicate accounting | `lib.rs:270–272,279–281,363–366` adds a test-only query counter alongside the existing sequence counter at line 372. The test at lines 614–642 uses only matching IPv4 addresses, for which both counters advance together. Remove the redundant counter in favor of the existing sequence count.
- Existing helpers and fixtures | I searched for `ConnectTCP`, `ConnectUDP`, `SOCK_DGRAM`, `recvmmsg`, `sendmmsg`, `sock_diag` and UDP test fixtures. `network/qvm-connect-tcp:16–18` checks port ranges but provides no datagram framing. `qubesagent/test_tools.py:14–16` supplies the existing conditional subprocess-test pattern. The new `udp_socket` fixtures at `qubesagent/test_connect_udp.py:144–149,331–336` are identical; retain one implementation.
- Guard coverage | `lib.rs:566–572` checks oversized-frame rejection directly. Lines 574–588 also exercise malformed input but verify that preceding valid frames survive. Keep the latter behavior test. The compile-fail examples in `batch.rs:74–77,230–233` enforce the borrowed-socket API contract.
- Public behavior | The split changes no forwarding defaults, operators, policy permissions or existing tests. Commit 2 adds test discovery and installs the Python test module. The default loopback bind, 256-sender limit and optional larger rings belong entirely to commit 1.

CHOICE: n/a

VERDICT: shrink
