# Facts: QubesOS/qubes-core-agent-linux#703, Add qubes.ConnectUDP and qvm-connect-udp [feat:mid]

Kind: feat (a feature a user asked for; no security claim). Title stays the commit subject with the tag:
`Add qubes.ConnectUDP and qvm-connect-udp [feat:mid]`. Reader: the package maintainer (marmarek, valpackett), who already
reviewed the code on 5 and 8 Dec; the body describes the branch as it is now, no history of revisions.

## What it adds and for whom

- Qubes has `qubes.ConnectTCP` and `qvm-connect-tcp` to reach a TCP service on 127.0.0.1 in another qube without a net
  qube, but nothing for UDP. A user asked for a UDP equivalent in QubesOS/qubes-issues#11335 (open, four reactions): for
  example, expose only a proxy's UDP port (SOCKS5, i2p) to a qube instead of giving it networking.
- This adds `qvm-connect-udp [--bind ADDRESS] [--max-senders N] [LOCALPORT]:QUBE:PORT` in the client qube and the
  `qubes.ConnectUDP` service in the target. The listener binds ADDRESS:LOCALPORT (127.0.0.1 by default) and carries all
  senders over one qrexec call to `qubes.ConnectUDP+PORT`, which sends to 127.0.0.1:PORT in the target and sends replies
  back to the sender they answer. If LOCALPORT is empty, PORT is used; if QUBE is empty, the policy chooses the target.
- Policy: the port comes only from the service argument, which dom0 policy authorizes. No allow rule is installed.
  Example: `qubes.ConnectUDP +53 work resolver allow` in dom0, then `qvm-connect-udp 1053:resolver:53` in `work`.
  A default deny line for `qubes.ConnectUDP` in dom0's 90-default.policy is a separate PR, QubesOS/qubes-core-admin#997
  (open); with the stock 4.3 policy, a late wildcard allow rule also lets calls through (step 2 of the live run).

## Design, in the code as it is now

- Wire format on the qrexec stream: each datagram is a frame of a 32-bit association id, a 16-bit length and the payload
  (at most 65507 bytes). Id 0 is control: the listener tells the service that an association was dropped. Each sender
  (address and port) gets its own source port in the target, so the service there can tell senders apart.
- Up to N senders (256 by default, at most 4096) have a place at a time. A sender quiet for 60 s loses its place; when all
  places are taken, a new sender takes the place of one quiet for at least a second. A refused call makes the forwarder exit.
- Loopback UDP drops datagrams when the receiving socket's buffer is full, and qrexec delivers in bursts. So both ends ask
  the kernel (sock_diag, no privilege needed) how full the receiving socket is and, while it is full, sleep for about as
  long as the receiver needs to make room at the pace it has read (at most 20 ms). A receiver that reads nothing for 250 ms
  gets datagrams without waiting, as with plain UDP.
- Batching: the listener receives up to 64 datagrams per call (recvmmsg), each end sends a sender's datagrams in one call
  (sendmmsg), and a run of one size to a local receiver goes as one UDP segmentation message.
- A call uses qrexec's 1 MiB rings only when the qube's gntalloc limit is at least 16384 pages (the GUI agent raises it);
  otherwise the default rings, because a 1 MiB call takes 513 of the default 1024 pages.
- Rust, in `qubes-rpc/connect-udp/` (tokio, tokio-util, bytes, futures-util, socket2, libc), built offline from the
  distribution's crates; Arch fetches the crates locked in `archlinux/Cargo.lock`; rustc 1.63 or later. Packaged in the RPM
  spec, Debian and Arch; man page `doc/vm-tools/qvm-connect-udp.rst`.
- valpackett asked on 8 Dec whether a 2k-line custom program is the right tool for a generic job, and noted that
  off-the-shelf tools don't support this; that design question is the maintainers' call. Her inline points were answered
  on 9 Dec. Don't argue the design in the body.

## Commits (tests in their own commit, each passes on its own)

1. `e1822e24` Add qubes.ConnectUDP and qvm-connect-udp: both programs, packaging, CI build dependencies, man page, README.
2. `b2c60a4f` Add tests for qubes.ConnectUDP and qvm-connect-udp: Rust unit tests and doc tests, and
   `qubesagent/test_connect_udp.py`, which runs both programs on real UDP sockets with qrexec-client-vm replaced by a shim;
   `run-tests` runs them and stops when the Rust tests fail.

`git diff --shortstat` against main 573c5c05: 17 files changed, 2905 insertions, 6 deletions.

## Verification

- CI's test job, per commit, in a Fedora 44 image with CI's Rust packages: commit 1 builds the crate and passes 35 Python
  tests; commit 2 passes 25 Rust unit tests, 4 doc tests and 61 Python tests; shellcheck clean on both. Decisive lines:
  `test result: ok. 18 passed; 0 failed`, `test result: ok. 7 passed; 0 failed`, `test result: ok. 4 passed; 0 failed`,
  `Ran 61 tests in 15.482s`, `OK`.
- End to end on 16 Dec 2026 on a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6, qrexec 4.3.15, stock qubes-core-dom0 4.3.53
  policy, kernel samepage merging off). Both commits were cherry-picked onto the 4.3.48 release (only `qubes-rpc/Makefile`
  differs, without `vm-log`, which exists only on main; README.md is not in 4.3.48), built as qubes-core-agent RPMs in a
  Fedora 44 container and installed in one Fedora 44 template used by a client qube with no net qube and a server qube
  running a small DNS responder on 127.0.0.1:53 (the host has no uplink for qubes). The stock template has no
  `qvm-connect-udp`.
- Results with this branch, before (no rule) and after (a rule) on the same system:

| Check (client, no net qube -> server) | Result |
|---|---|
| Stock 4.3.48 template | no `/usr/bin/qvm-connect-udp`, no `qubes.ConnectUDP` |
| No policy rule | `qubes.ConnectUDP+53 was refused`, forwarder exits |
| `qubes.ConnectUDP +53 client server allow`, DNS queries via `qvm-connect-udp 1053:server:53` | 200/200 answered with matching ids |
| Same rule, a call to +5353 | refused |
| WireGuard through `qvm-connect-udp 51821:server:51820` (rule +51820) | handshake, 5/5 pings |
| `qvm-connect-tcp 2222:server:2222` with its own rule (regression) | `tcp-ok` |

- Decisive verbatim lines (from the run log):
  ```
  qvm-connect-udp: qubes.ConnectUDP+53 was refused
  answered with matching id: 200/200
  qvm-connect-udp: qubes.ConnectUDP+5353 was refused
  5 packets transmitted, 5 received, 0% packet loss, time 2005ms
  tcp-ok
  ```
- Full logs, the harness and the backport comparison: PROOF_URL

## Not covered

- Debian packages were not installed (only the Fedora 44 RPMs); a real upstream DNS server and QUIC were not used;
  `--bind 0.0.0.0` and `--max-senders` were not exercised in this live run; the Python contract tests cover them
  (`test_11_bind_to_all_addresses`, `test_12_more_than_256_senders`, `test_13_new_sender_waits_for_a_quiet_place`). Throughput and pacing measurements under load are in
  the PR's earlier comments (https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7539294005), not
  repeated here.

## References

- Fixes QubesOS/qubes-issues#11335
- Related: QubesOS/qubes-core-admin#997 (default deny for qubes.ConnectUDP)

## Last line (added by the lane, not the writer)

Written with AI assistance: a user asked for the feature, AI models wrote the code and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.

Per-step models (proof page): request by a user (qubes-issues#11335); code first version GPT 6.2 Astra (3 Dec), revisions of 4-9 Dec not in our records, 16 Dec revision Claude Opus 5.5; review GPT 6.3 Astra (council RV3CAL-703 rounds 1-4); builds, CI and live runs Claude Opus 5.5; text Claude Fable 5.1 (prose_writer), cut by GPT 6.3 Astra.
