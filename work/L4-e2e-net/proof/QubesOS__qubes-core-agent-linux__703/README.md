# QubesOS/qubes-core-agent-linux#703: qubes.ConnectUDP and qvm-connect-udp (live test)

**Result: the new service works end to end on a live Qubes OS 4.3.2 system (bare metal), installed from the
built RPMs.** A client qube without a NetVM forwarded DNS queries with `qvm-connect-udp` to a resolver on
127.0.0.1:53 in another qube, and a WireGuard tunnel between the two qubes came up through it and carried
traffic. Without a matching policy rule the call was refused and `qvm-connect-udp` exited; `qvm-connect-tcp`
was unaffected. The stock 4.3.48 agent has no `qvm-connect-udp` or `qubes.ConnectUDP` at all.

| Check (client `e2e-l4-uc`, no NetVM -> server `e2e-l4-us`) | Result with #703 |
|---|---|
| Stock 4.3.48 template | `/usr/bin/qvm-connect-udp` and `/etc/qubes-rpc/qubes.ConnectUDP` don't exist |
| No policy rule for `qubes.ConnectUDP` | `qubes.ConnectUDP+53 was refused`, forwarder exits |
| `qubes.ConnectUDP +53 e2e-l4-uc e2e-l4-us allow`: 2 DNS queries via `qvm-connect-udp 1053:e2e-l4-us:53` | answered, ids match |
| Same rule, 200 queries in a row | 200/200 answered with matching ids |
| Same rule, a call to +5353 | refused |
| WireGuard (`wg`, kernel module) client endpoint `127.0.0.1:51821` -> `qvm-connect-udp 51821:e2e-l4-us:51820`, rule `+51820` | handshake ok, 5/5 pings over the tunnel, 732 B received / 820 B sent |
| Regression: `qvm-connect-tcp 2222:e2e-l4-us:2222` with its own rule | `tcp-ok` |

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
  KSM off, dom0 boot_id `ef0697c8`.

## Not covered
- Real upstream DNS (relay to a resolver) and throughput/pacing under load; the PR's own measurements are in
  its description.
- Debian 13 packages (only the Fedora 44 RPMs were built and installed here).
- Binding to `0.0.0.0` and the 256-sender limit raised in review (`--max-senders`) were not exercised.
