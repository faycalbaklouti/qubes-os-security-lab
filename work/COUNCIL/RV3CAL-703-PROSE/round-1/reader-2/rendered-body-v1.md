A user asked for a UDP equivalent of `qvm-connect-tcp` to expose only a proxy's UDP port to a qube without a net qube.

Run `qvm-connect-udp [--bind ADDRESS] [--max-senders N] [LOCALPORT]:QUBE:PORT` in the client qube. The listener binds 127.0.0.1:LOCALPORT and carries all senders over one qrexec call to `qubes.ConnectUDP+PORT`, which forwards datagrams to 127.0.0.1:PORT in the target and returns replies to the original sender. The target service distinguishes senders by their separate source ports. The limit is 256 concurrent senders by default (up to 4096 with `--max-senders`). Entries expire after 60 s of inactivity. The port comes only from the service argument, so dom0 policy decides which ports a qube can reach. No allow rule is installed.

Loopback UDP drops datagrams when the receiving socket's buffer is full, and qrexec delivers in bursts. Both ends use unprivileged sock_diag queries to check the receive buffer and wait up to 20 ms at a time while it is full. After 250 ms without a read, forwarding resumes without waiting.

Both Rust programs build offline from distribution crates; Arch fetches the versions in `archlinux/Cargo.lock`. RPM, Debian and Arch packages include a man page. 

QubesOS/qubes-core-admin#997 adds the default deny rule for `qubes.ConnectUDP` to dom0's 90-default.policy. Until it merges, a late wildcard rule in stock 4.3 allows these calls.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11335

Written with AI assistance: a user asked for the feature, AI models wrote the code and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
