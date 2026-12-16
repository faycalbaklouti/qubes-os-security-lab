A user asked for a UDP equivalent of `qvm-connect-tcp` to expose only a proxy's UDP port to a qube without a net qube.

Run `qvm-connect-udp [--bind ADDRESS] [--max-senders N] [LOCALPORT]:QUBE:PORT` in the client qube. The listener binds 127.0.0.1:LOCALPORT and carries all senders over one qrexec call to `qubes.ConnectUDP+PORT`, which forwards datagrams to 127.0.0.1:PORT in the target and returns replies to the original sender. The target service distinguishes senders by their separate source ports. The limit is 256 concurrent senders by default (up to 4096 with `--max-senders`). Entries expire after 60 s of inactivity. The port comes only from the service argument, so dom0 policy decides which ports a qube can reach. No allow rule is installed.

Loopback UDP drops datagrams when the receiving socket's buffer is full, and qrexec delivers in bursts. Both ends use unprivileged sock_diag queries to check the receive buffer and wait up to 20 ms at a time while it is full. After 250 ms without a read, forwarding resumes without waiting.

Both Rust programs build offline from distribution crates; Arch fetches the versions in `archlinux/Cargo.lock`. RPM, Debian and Arch packages include a man page.

QubesOS/qubes-core-admin#997 adds the default deny rule for `qubes.ConnectUDP` to dom0's 90-default.policy. Until it merges, a late wildcard rule in stock 4.3 allows these calls.

<details><summary><strong>Testing and verification</strong></summary>

CI passes on both commits in a Fedora 44 image: the first builds the crate and passes 35 Python tests; the second passes 25 Rust unit tests, 4 doc tests and 61 Python tests. I also built RPMs from both commits cherry-picked onto 4.3.48 and installed them in a Fedora 44 template on a bare-metal Qubes OS 4.3.2 system, with a client qube that has no net qube and a server qube running a DNS responder on 127.0.0.1:53. Without a rule the call was refused and the forwarder exited; with `qubes.ConnectUDP +53 client server allow`, 200 of 200 DNS queries through `qvm-connect-udp 1053:server:53` came back with matching ids, a call to +5353 was still refused, and WireGuard through the forwarder completed its handshake and 5 of 5 pings. `qvm-connect-tcp` still works with its own rule. I did not install the Debian packages; only the Python tests exercised `--bind` and `--max-senders`; logs, the harness and the backport comparison are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-core-agent-linux__703/README.md.

</details>

<details><summary>Decisive lines</summary>

```
qvm-connect-udp: qubes.ConnectUDP+53 was refused
answered with matching id: 200/200
qvm-connect-udp: qubes.ConnectUDP+5353 was refused
5 packets transmitted, 5 received, 0% packet loss, time 2005ms
tcp-ok
```

</details>

Fixes QubesOS/qubes-issues#11335

Written with AI assistance: a user asked for the feature, AI models wrote the code and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
