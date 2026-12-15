Adds `qvm-connect-udp` and the `qubes.ConnectUDP` service, forwarding UDP datagrams between qubes the way `qvm-connect-tcp` and `qubes.ConnectTCP` do for TCP. Implements QubesOS/qubes-issues#11335.

```
# dom0, /etc/qubes/policy.d/30-connect-udp.policy
qubes.ConnectUDP +53 work resolver allow
# in work
qvm-connect-udp 1053:resolver:53
```

### Design summary

- `qvm-connect-udp [--bind ADDRESS] [--max-senders N] [LOCALPORT]:QUBE:PORT` multiplexes senders over one qrexec call to `qubes.ConnectUDP+PORT` (sending to `127.0.0.1:PORT`, port authorized solely by dom0 policy; no default allow rule is installed, explicit deny is in QubesOS/qubes-core-admin#997).
- Each datagram carries a 32-bit sender id (never reused within a call) and 16-bit length; each sender gets its own target source port (up to 256 active senders by default, max 4096, 60 s idle timeout).
- Both ends pace against loopback socket fill via unprivileged `sock_diag`, batch small datagrams with `recvmmsg`/`sendmmsg`, and opt into qrexec 1 MiB buffers only when `gntalloc` limit >= 16,384.
- Written in Rust (`tokio`, `socket2`, `libc`, offline distro crates, `rustc >= 1.63`), with man page `doc/vm-tools/qvm-connect-udp.rst`.

### Verification

- 25 Rust unit tests, 4 doc tests, and 26 socket/process contract tests (`qubesagent/test_connect_udp.py`) pass with warnings as errors across Debian 12/13/forky, Ubuntu 24.04, Fedora 44/45, and Arch; packages build reproducibly.
- Passed 10 live nested Qubes OS 4.3.2 checks under dom0 policy (`qubes.ConnectUDP`, 0 and 65,507 B datagrams, sender limits, `--bind`, denied port, buffer choice).
- On real hardware (via `qubes.VMShell`), 0 receiver drops across 395 runs (22 current version); slow-receiver CPU dropped 5-10x. Not tested with a real protocol such as QUIC or WireGuard.

<details><summary>Detailed design, unsafe audit, and real-hardware drop numbers</summary>

- Loopback pacing: while the receiving socket is full, the sender sleeps based on the receiver's reading pace (other senders on the same call also wait); a receiver silent for 250 ms gets datagrams without waiting.
- `unsafe` blocks (almost all for `recvmmsg`/`sendmmsg`) are documented in [this comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7499803320).
- At 2-vCPU saturation (~513k small datagrams/s), the current version lost 0.9% at the sending listener across 3 of 8 runs (0% in 8 for the previous pacer in that batch; over 99 runs, previous pacer lost 0.8%, earlier current versions 2.2%; 8 runs are too few to rank). Full numbers in [this comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7539294005).
- Arch builds fetch crates locked in `archlinux/Cargo.lock`.

</details>

Written with AI assistance.