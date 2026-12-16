# QubesOS/qubes-core-agent-linux#703: qubes.ConnectUDP and qvm-connect-udp (live test)

**Result: the new service works end to end on a live Qubes OS 4.3.2 system (bare metal), installed from the
built RPMs.** A client qube without a net qube forwarded DNS queries with `qvm-connect-udp` to a resolver on
127.0.0.1:53 in another qube, and a WireGuard tunnel between the two qubes came up through it and carried
traffic. Without a matching policy rule the call was refused and `qvm-connect-udp` exited; `qvm-connect-tcp`
was unaffected. The stock 4.3.48 agent has no `qvm-connect-udp` or `qubes.ConnectUDP` at all.

This page names the two qubes by role, client and server; the logs use the lab's own names for them.

| Check (client, no net qube -> server) | Result with #703 |
|---|---|
| Stock 4.3.48 template | `/usr/bin/qvm-connect-udp` and `/etc/qubes-rpc/qubes.ConnectUDP` don't exist |
| No policy rule for `qubes.ConnectUDP` | `qubes.ConnectUDP+53 was refused`, forwarder exits |
| `qubes.ConnectUDP +53 client server allow`: 2 DNS queries via `qvm-connect-udp 1053:server:53` | answered, ids match |
| Same rule, 200 queries in a row | 200/200 answered with matching ids |
| Same rule, a call to +5353 | refused |
| WireGuard (`wg`, kernel module) client endpoint `127.0.0.1:51821` -> `qvm-connect-udp 51821:server:51820`, rule `+51820` | handshake ok, 5/5 pings over the tunnel, 732 B received / 820 B sent |
| Regression: `qvm-connect-tcp 2222:server:2222` with its own rule | `tcp-ok` |

How the default dom0 policy treats a late wildcard rule is QubesOS/qubes-core-admin#997 (tested with these same
packages, `logs/run-stock-dom0.txt` and `logs/run-with-997-dom0.txt`).

## What was tested
- PR head tested: `47c7d183c0a7e4a4761a7808791900fd40f06474`. The Rust crate (`qubes-rpc/connect-udp/`) and
  the tests are byte-identical to the PR head; for 4.3 the commit was cherry-picked onto `v4.3.48` with two
  conflicts resolved by hand: `README.md` (kept the 4.3 version) and `qubes-rpc/Makefile` (the PR's build and
  install lines, without `vm-log`, which only exists on `main`), see `backport-equivalence.txt`. Built as
  `qubes-core-agent*-4.3.48-1.l4pr703.fc44` RPMs in a Fedora 44 container with the distribution's Rust crates
  (offline cargo build, as the spec does) and installed with `dnf upgrade` into a template clone used by both
  qubes (`logs/template-install.txt`). `wireguard-tools` 1.0.20260223 (Fedora 44 package) was added to that
  template for the WireGuard step (`logs/wireguard-tools-install.txt`).
- The host has no uplink for qubes, so the server qube runs a minimal DNS responder on 127.0.0.1:53 (answers
  A 192.0.2.80 for any name) instead of relaying to a real resolver. Script: `logs/s703.sh`.
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, `qubes-core-qrexec` 4.3.15, VM kernel 6.18.66-2,
  kernel samepage merging off, dom0 boot_id `ef0697c8`.

## The revision of 16 Dec

The PR now has two commits: `e3220e1b` adds the programs, their packaging and documentation, and `36ca735a` adds the
tests. Against the tested head they change no line of the forwarding code. The revision removes the claim that the
listener never reuses an id within a call (its 32-bit counter wraps), makes `run-tests` stop when the Rust tests fail,
and removes two pieces of duplicated test code. So the live run above still covers the behaviour.

- Each commit passes `./run-tests` and CI's shellcheck line on its own in a Fedora 44 image with CI's Rust packages:
  the first commit builds the crate and passes 35 Python tests; the second passes 25 Rust unit tests, 4 doc tests and
  61 Python tests (`logs/ci/`).
- With a deliberately failing Rust test added in a scratch copy, `run-tests` of the tested head printed
  "test result: FAILED. 18 passed; 1 failed" and still exited 0; with the second commit it exits 2.

## Not covered
- Real upstream DNS (relay to a resolver) and throughput/pacing under load; the PR's own measurements are in
  its description.
- Debian 13 packages (only the Fedora 44 RPMs were built and installed here).
- Binding to `0.0.0.0` and the 256-sender limit raised in review (`--max-senders`) were not exercised.

Models used: first version of the code by GPT 6.2 Astra, later revisions of 4-9 Dec by models not in our records, live tests and this page's first version by Claude Opus 5.5, the revision of 16 Dec (split, documentation and test fixes, CI runs) and this text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance: AI models did every step on this page, from the code to the tests and the text, and no step was done by hand.
