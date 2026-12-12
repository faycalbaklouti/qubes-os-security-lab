# qubes-firewall with IPv6 enabled: `drop proto=...` rules are skipped by packets with a Destination Options header (live before/after, bare-metal Qubes 4.3.2)

Tracker advisory 24. Not reported upstream yet; the fix is not in `main` (`573c5c05` still emits `ip6 nexthdr`).

When IPv6 is enabled (`qvm-features <netvm> ipv6 1`, off by default), `qubes-firewall` turns a `proto=udp|tcp|icmp` rule into `ip6 nexthdr <proto>`. That only looks at the first Next Header field, so a packet that carries an IPv6 extension header (here an 8-byte PadN Destination Options header) does not match the rule. In a qube with `drop proto=udp`, `drop proto=tcp dstports=80`, `accept`, such packets went out. With the patch (`0002-...patch`: `meta l4proto` instead of `ip6 nexthdr`, 1 line + test), they are dropped. The same mismatch also made `accept proto=udp ...` rules drop legitimate packets that carry an extension header; the patch fixes that too.

Correction to the advisory: setting `IPV6_DSTOPTS` needs `CAP_NET_RAW`. As a normal user it fails with `PermissionError: [Errno 1] Operation not permitted` (shown in the logs). The sender here runs as root in the client qube, which in a default AppVM is available through passwordless `sudo`. So the bypass needs root inside the qube, not just any process.

## Result

`tcpdump` in the upstream qube `e2e-b2b-net`, client sends 2 rounds of: plain UDP, plain TCP SYN to port 80, and the same two with a PadN header, to `2001:db8::77`:

| Client rules | shipped 4.3.48 | patched (`4.3.48-1.b2b.fix24`) |
|---|---|---|
| A. `drop proto=udp`, `drop proto=tcp dstports=80`, `accept` | **4 packets, all `DSTOPT (padn)`** (UDP and TCP:80); plain ones blocked | 0 packets |
| B. regression: `accept proto=tcp dstports=443`, `drop` | 0 | 0 |
| C. regression: `accept proto=udp dstports=53531`, `drop` | 2 (plain UDP only; PadN UDP wrongly dropped) | 4 (plain + PadN UDP); TCP:80 dropped |

Generated chain on the stock package: `ip6 nexthdr udp reject ...`; on the patched one: `meta l4proto udp reject ...`.

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, dom0 boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`, KSM off.
- Topology: `e2e-b2b-cli` -> `e2e-b2b-fw` (`qubes-firewall`) -> `e2e-b2b-net` (`ipv6` feature set, `tcpdump`), clones of `fedora-44-xfce` (+ `tcpdump-4.99.6-3.fc44` for the capture). Client address `fd09:24ef:4179::a89:a`.
- Stock: shipped `qubes-core-agent-4.3.48-1.fc44` (`firewall.py` md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`).
- Patched: `qubes-core-agent-4.3.48-1.b2b.fix24.fc44` built from `v4.3.48` + the patch with the repo's spec in a `fedora:44` container (`firewall.py` md5 `ebc205ec425be1a1c290581ca265f86b`). The patch applies unchanged to `main`.
- Unit tests: `qubesagent/test_firewall.py` 22/22 with the patch; on unpatched `main` the updated `test_003_prepare_rules6` fails (`unit-firewall.txt`, `unit-main.txt`).

## Logs

`fw24-before.txt`, `fw24-after.txt`, scripts `setup-fw.sh`, `run-fw24.sh`, `send.py`.

## Not covered

- ICMPv6 rules (`proto=icmp`) were not sent live; the unit test covers the generated rule.
- Only the PadN Destination Options header was tried; `meta l4proto` uses the kernel's transport-header lookup, which skips all extension headers.
- All throwaway qubes were removed afterwards.
