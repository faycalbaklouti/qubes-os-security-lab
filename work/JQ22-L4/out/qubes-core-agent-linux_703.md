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

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qrexec 4.3.15, stock `qubes-core-dom0` 4.3.53 policy). This commit was cherry-picked onto the 4.3.48 release, built into `qubes-core-agent` RPMs and installed in one Fedora 44 template used by both qubes. The Rust crate, service and packaging files are identical to this head; only `qubes-rpc/Makefile` (adapted to the 4.3 build) and `README.md` differ, see [backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eceb2105240e03d545037b34fd298424d7b021b6/proofs/QubesOS__qubes-core-agent-linux__703/backport-equivalence.txt). The client qube had no NetVM.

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

With the stock 4.3 policy a late `qubes.ConnectUDP * @anyvm @anyvm allow` rule still lets calls through; QubesOS/qubes-core-admin#997 adds the default deny, and its run with these packages is in that PR. Not tested: Debian packages, QUIC, and a real upstream DNS server (the resolver was a local test server). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3178419802). Full logs: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eceb2105240e03d545037b34fd298424d7b021b6/proofs/QubesOS__qubes-core-agent-linux__703/README.md). Qube names in the trace are shortened to `test-*`.

<details><summary>Full run with this PR: refusal, DNS, other port, WireGuard, qvm-connect-tcp</summary>

```
### run wg-stockdom0: template test-t703  [2026-12-12T19:43:13Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen_version            : 4.19.6
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny
qubes-core-agent-4.3.48-1.pr703.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.pr703.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
lrwxrwxrwx. 1 root root     34 Dec 12 10:05 /etc/qubes-rpc/qubes.ConnectUDP -> /usr/lib/qubes/connect-udp-service
-rwxr-xr-x. 1 root root 704184 Dec 12 10:05 /usr/bin/qvm-connect-udp
64d61d8d92776e892ec8fdae8355faf612ad50c10df129091181b56e07cf0271  /usr/bin/qvm-connect-udp
2100f93799b0caef331619c4a1ba0407220cd5140eac1acf3118e79e88cc5d7c  /usr/lib/qubes/connect-udp-service
(client has no NetVM)
UNCONN 0      0          127.0.0.1:53        0.0.0.0:*   
ok
### 1: no policy rule for qubes.ConnectUDP (default)  [2026-12-12T19:43:15Z]
1828 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0
### 2: late wildcard rule in /etc/qubes/policy.d/95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-12T19:43:28Z]
1905 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
forwarder processes still running: 1
### 3: explicit rule in /etc/qubes/policy.d/30-test-udp.policy: qubes.ConnectUDP +53 test-uc test-us allow  [2026-12-12T19:43:31Z]
1981 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
forwarder processes still running: 1
### 3b: same rule, 200 queries in a row (integrity)  [2026-12-12T19:43:33Z]
answered with matching id: 200/200
### 3c: other port not allowed by the explicit rule (+5353)  [2026-12-12T19:43:36Z]
DNS example.org -> no answer (timeout)
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused
### 4: WireGuard tunnel through qvm-connect-udp (+51820)  [2026-12-12T19:43:44Z]
5 packets transmitted, 5 received, 0% packet loss, time 2005ms
  latest handshake: 4 seconds ago
  transfer: 732 B received, 820 B sent
### 5: regression: qvm-connect-tcp still works (qubes.ConnectTCP +2222)  [2026-12-12T19:43:51Z]
tcp-ok
### end wg-stockdom0  [2026-12-12T19:43:54Z]
```

Full log: [run-wireguard.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eceb2105240e03d545037b34fd298424d7b021b6/proofs/QubesOS__qubes-core-agent-linux__703/logs/run-wireguard.txt)

</details>

<details><summary>Detailed design, unsafe audit, and real-hardware drop numbers</summary>

- Loopback pacing: while the receiving socket is full, the sender sleeps based on the receiver's reading pace (other senders on the same call also wait); a receiver silent for 250 ms gets datagrams without waiting.
- `unsafe` blocks (almost all for `recvmmsg`/`sendmmsg`) are documented in [this comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7499803320).
- At 2-vCPU saturation (~513k small datagrams/s), the current version lost 0.9% at the sending listener across 3 of 8 runs (0% in 8 for the previous pacer in that batch; over 99 runs, previous pacer lost 0.8%, earlier current versions 2.2%; 8 runs are too few to rank). Full numbers in [this comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7539294005).
- Arch builds fetch crates locked in `archlinux/Cargo.lock`.

</details>

Written with AI assistance.
