Qubes has `qubes.ConnectTCP` and `qvm-connect-tcp`, but nothing for UDP. A user asked for a UDP equivalent in QubesOS/qubes-issues#11335, for example to expose only a proxy's UDP port to a qube instead of giving it a net qube.

This adds `qvm-connect-udp [--bind ADDRESS] [--max-senders N] [LOCALPORT]:QUBE:PORT` in the client qube and the `qubes.ConnectUDP` service in the target. The listener binds 127.0.0.1:LOCALPORT and carries all senders over one qrexec call to `qubes.ConnectUDP+PORT`, which sends to 127.0.0.1:PORT in the target and sends replies back to the sender they answer. Each sender gets its own source port in the target, so the service there can tell them apart. Up to 256 senders have a place at a time (at most 4096 with `--max-senders`); a sender quiet for 60 s loses its place. The port comes only from the service argument, so dom0 policy decides which ports a qube can reach. No allow rule is installed.

Loopback UDP drops datagrams when the receiving socket's buffer is full, and qrexec delivers in bursts. So both ends ask the kernel (sock_diag, no privilege needed) how full the receiving socket is and wait while it is full, at most 20 ms at a time. A receiver that reads nothing for 250 ms gets datagrams without waiting, as with plain UDP.

Both programs are Rust, in `qubes-rpc/connect-udp/`, built offline from the distribution's crates; Arch fetches the crates locked in `archlinux/Cargo.lock`. They are packaged for RPM, Debian and Arch, with a man page. The second commit adds the tests: Rust unit tests, and `qubesagent/test_connect_udp.py`, which runs both programs on real UDP sockets with qrexec-client-vm replaced by a shim.

The default deny line for `qubes.ConnectUDP` in dom0's 90-default.policy is QubesOS/qubes-core-admin#997. Until that is merged, a late wildcard allow rule in the stock 4.3 policy also lets these calls through.

<details><summary><strong>Testing and verification</strong></summary>

CI's test job passes on each commit in a Fedora 44 image: the first builds the crate and passes the 35 Python tests, the second passes 25 Rust unit tests, 4 doc tests and 61 Python tests. I also built RPMs from both commits cherry-picked onto 4.3.48 and installed them in a Fedora 44 template on a bare-metal Qubes OS 4.3.2 system, with a client qube that has no net qube and a server qube running a DNS responder on 127.0.0.1:53. Without a rule the call was refused and the forwarder exited; with `qubes.ConnectUDP +53 client server allow`, 200 of 200 DNS queries through `qvm-connect-udp 1053:server:53` came back with matching ids, a call to +5353 was still refused, and WireGuard through the forwarder completed its handshake and 5 of 5 pings. `qvm-connect-tcp` still works with its own rule. I did not install the Debian packages, and `--bind` and `--max-senders` were exercised only by the Python tests, not on the live system; logs, the harness and the backport comparison are at PROOF_URL.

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
