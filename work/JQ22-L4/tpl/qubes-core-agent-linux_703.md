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
- On real hardware (via `qubes.VMShell`), 0 receiver drops across 395 runs (22 current version); slow-receiver CPU dropped 5-10x.

### Tested end to end

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qrexec 4.3.15, stock `qubes-core-dom0` 4.3.53 policy). This commit was cherry-picked onto the 4.3.48 release, built into `qubes-core-agent` RPMs and installed in one Fedora 44 template used by both qubes. The Rust crate, service and packaging files are identical to this head; only `qubes-rpc/Makefile` (adapted to the 4.3 build) and `README.md` differ, see [backport-equivalence.txt](@@LOG QubesOS__qubes-core-agent-linux__703 backport-equivalence.txt@@). The client qube had no NetVM.

| Check | Result |
|---|---|
| Stock template | no `qvm-connect-udp`, no `qubes.ConnectUDP` |
| No policy rule | refused, forwarder exits |
| `qubes.ConnectUDP +53 client server allow`, DNS to a test resolver | 200/200 answers with matching ids |
| Port not in that rule (`+5353`) | refused |
| WireGuard tunnel through `qvm-connect-udp` (`+51820`) | handshake, 5/5 pings |
| `qvm-connect-tcp` (`qubes.ConnectTCP +2222`) | still works |

```
### 3b: same rule, 200 queries in a row (integrity)
answered with matching id: 200/200
### 4: WireGuard tunnel through qvm-connect-udp (+51820)
5 packets transmitted, 5 received, 0% packet loss, time 2005ms
  latest handshake: 4 seconds ago
  transfer: 732 B received, 820 B sent
```

With the stock 4.3 policy a late `qubes.ConnectUDP * @anyvm @anyvm allow` rule still lets calls through; QubesOS/qubes-core-admin#997 adds the default deny, and its run with these packages is in that PR. Not tested: Debian packages, QUIC, and a real upstream DNS server (the resolver was a local test server). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3178419802). Full logs: [proof](@@PROOF QubesOS__qubes-core-agent-linux__703@@). Qube names in the trace are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-agent-linux__703 | With #703: WireGuard | Full run with this PR: refusal, DNS, other port, WireGuard, qvm-connect-tcp@@

<details><summary>Detailed design, unsafe audit, and real-hardware drop numbers</summary>

- Loopback pacing: while the receiving socket is full, the sender sleeps based on the receiver's reading pace (other senders on the same call also wait); a receiver silent for 250 ms gets datagrams without waiting.
- `unsafe` blocks (almost all for `recvmmsg`/`sendmmsg`) are documented in [this comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7499803320).
- At 2-vCPU saturation (~513k small datagrams/s), the current version lost 0.9% at the sending listener across 3 of 8 runs (0% in 8 for the previous pacer in that batch; over 99 runs, previous pacer lost 0.8%, earlier current versions 2.2%; 8 runs are too few to rank). Full numbers in [this comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7539294005).
- Arch builds fetch crates locked in `archlinux/Cargo.lock`.

</details>

Written with AI assistance.