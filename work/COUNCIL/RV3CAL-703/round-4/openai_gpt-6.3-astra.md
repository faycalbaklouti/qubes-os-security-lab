BLOCKING: none

NON-BLOCKING:
- The smallest feature forwards UDP datagrams over one qrexec call and routes replies to the original senders. The diff also handles bursts, slow receivers and ring sizing. | Keep those paths. They address distinct forwarding constraints.
- `qubes-rpc/connect-udp/src/bin/qvm-connect-udp.rs:88-142` owns sender admission, activity and expiry. Lines 178-181 and 231-233 emit removal frames for eviction and expiry respectively. Lines 202-216 schedule the sole expiry timer. | Keep the round-4 removal. After expiry, the next deadline is later or absent, so clearing `armed` separately was redundant.
- `src/bin/connect-udp-service.rs:30-50,120-160` owns target sockets and their lifetime. `src/lib.rs:151-245,289-350` owns pacing in both directions. `src/batch.rs:169-220,234-258` shares segmentation eligibility between accounting, sending and fallback. | Keep these separate responsibilities. `Room::learn()` already excludes intervals below 2 ms before calling `rate()`.
- I searched the base for `ConnectTCP`, `SOCK_DGRAM`, `recvmmsg`, `sendmmsg`, `UDP_SEGMENT`, `gntalloc` and UDP test fixtures. `network/qvm-connect-tcp:16-39` provides the port and target convention, and `qubesagent/test_tools.py:8-22` provides the subprocess test pattern. Neither implements UDP associations. | Keep the shared `parse_port`, `Frames`, `runs` and `UdpTestCase` helpers.
- `src/lib.rs:822-834` now checks the returned pause on both sides of the 250 ms boundary. The recorded mutation fails with 3.2768 ms instead of 100 µs. | Keep the rewritten test. The malformed-frame and argument tests check observable rejection, and the compile-fail examples check the socket borrowing contract. No guard-only test warrants deletion.
- `doc/vm-tools/qvm-connect-udp.rst:48-51` promises an entire run in one read, although `src/batch.rs:235-258` limits each message and can disable segmentation. | Shrink the claim to “A program that enables UDP_GRO may receive several datagrams in one read.”
- The new listener defaults to loopback and 256 senders. The service caps associations at 4096. No existing TCP default, policy rule or test changes. `run-tests:13` now propagates Rust test failures. | Keep the failure propagation. The supplied CI results cover both commits.
- `DECISION.md:45-54` retains earlier log names, the claim that no forwarding code changed, and the previous insertion count. | Remove those stale references. I verified tree `87e1e5f6246d5fd434b92aa44591006971e8a1dc` and 2,905 insertions against `573c5c05`. The two `git diff --check` findings are valid reStructuredText heading underlines.

CHOICE: n/a

VERDICT: ship
