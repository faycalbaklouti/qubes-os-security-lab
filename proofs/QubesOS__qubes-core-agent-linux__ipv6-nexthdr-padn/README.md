# qubes-firewall with IPv6 enabled: packets with a Destination Options header skip `drop proto=...` rules (live before/after, bare-metal Qubes OS 4.3.2)

A compromised qube with root inside it can get IPv6 packets past the firewall rules that dom0 sets for it, when its net qube has IPv6 enabled, which is off by default. A rule that drops one protocol is skipped by packets of that protocol that carry an extension header. In a qube with the rules `drop proto=udp`, `drop proto=tcp dstports=80`, `accept`, such packets went out with the shipped agent on a live bare-metal system. With the patched package they were dropped. The tested sender needed `CAP_NET_RAW` and ran as root inside the qube.

This is [advisory 24](../../advisories/02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md) of this tracker. The fix was sent upstream on 12 December 2026 as [QubesOS/qubes-core-agent-linux#714](https://github.com/QubesOS/qubes-core-agent-linux/pull/714), which is open on 18 December 2026. Its commit was rewritten on 16 December 2026 (head `4513cf8c`) with a new message and the same tree, and its description now links the [record of that revision](../QubesOS__qubes-core-agent-linux__714-ipv6-l4proto-v3/README.md). When this was tested, `main` (`573c5c05`) still emitted `ip6 nexthdr`.

## Result

`tcpdump` ran in the upstream qube. The client sent 2 rounds to `2001:db8::77`: plain UDP, a plain TCP SYN to port 80, and the same two with a PadN header.

The patched package is `4.3.48-1.b2b.fix24`. The client had one of three rule sets, and B and C are regression checks:

- A. `drop proto=udp`, `drop proto=tcp dstports=80`, `accept`
- B. `accept proto=tcp dstports=443`, `drop`
- C. `accept proto=udp dstports=53531`, `drop`

| Client rules | shipped 4.3.48 | patched |
|---|---|---|
| A | **4 packets, all with the header** (UDP and TCP:80); plain ones blocked | 0 packets |
| B, regression | 0 | 0 |
| C, regression | 2 (plain UDP only; PadN UDP wrongly dropped) | 4 (plain + PadN UDP); TCP:80 dropped |

`tcpdump` shows the 4 packets of row A as `DSTOPT (padn)`. The generated chain on the stock package has `ip6 nexthdr udp reject ...`. On the patched one it has `meta l4proto udp reject ...`.

Raw logs: [`fw24-before.txt`](fw24-before.txt) and [`fw24-after.txt`](fw24-after.txt). The scripts are [`setup-fw.sh`](setup-fw.sh), [`run-fw24.sh`](run-fw24.sh) and [`send.py`](send.py).

## What breaks and why

IPv6 is off by default. It is enabled with `qvm-features <NET_QUBE> ipv6 1`. Then `qubes-firewall` turns a `proto=udp|tcp|icmp` rule into `ip6 nexthdr <PROTO>`. That only looks at the first Next Header field. So a packet that carries an IPv6 extension header does not match the rule. Here the header is an 8-byte PadN Destination Options header.

The patch uses `meta l4proto` instead of `ip6 nexthdr`: 1 line plus the test ([`0002-firewall-match-IPv6-L4-protocol-with-meta-l4proto-in.patch`](0002-firewall-match-IPv6-L4-protocol-with-meta-l4proto-in.patch)).

The same mismatch also made `accept proto=udp ...` rules drop legitimate packets that carry an extension header. The patch fixes that too (row C).

## Who can send such packets

The sender used `IPV6_DSTOPTS`, which requires `CAP_NET_RAW`. As a normal user the call fails with `PermissionError: [Errno 1] Operation not permitted`, as the logs show. So the sender ran as root in the client qube. In a default app qube any process can become root through passwordless `sudo`. Other ways to send an extension header were not tried. Advisory 24 carries this correction since 12 December 2026.

## Environment

- Bare-metal Qubes OS 4.3.2 with Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41 and `qubes-core-dom0-4.3.53-1.fc41`. The dom0 boot_id is `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`. KSM was off, and the test measures pass or fail, not a timing or memory figure.
- Chain: client -> firewall qube running `qubes-firewall` -> upstream qube, which has the `ipv6` feature set and runs `tcpdump`. All three are clones of `fedora-44-xfce`, plus `tcpdump-4.99.6-3.fc44` for the capture. The client address is `fd09:24ef:4179::a89:a`. In the logs the three names end in `-cli`, `-fw` and `-net`.
- Stock: the shipped `qubes-core-agent-4.3.48-1.fc44`, where `firewall.py` has md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`.
- Patched: `qubes-core-agent-4.3.48-1.b2b.fix24.fc44`, where `firewall.py` has md5 `ebc205ec425be1a1c290581ca265f86b`. It was built from `v4.3.48` + the patch, with the spec file of the repository, in a `fedora:44` container. The patch applies unchanged to `main`.
- Unit tests: `qubesagent/test_firewall.py` passes 22/22 with the patch ([`unit-firewall.txt`](unit-firewall.txt)). With the updated test file on unpatched `main`, 3 of the 22 tests fail, including `test_003_prepare_rules6` ([`unit-main.txt`](unit-main.txt)).

## Not covered

- ICMPv6 rules (`proto=icmp`) were not sent live. The unit test covers the generated rule.
- Only the PadN Destination Options header was tried. `meta l4proto` uses the transport-header lookup of the kernel, which skips all extension headers.

All throwaway qubes were removed afterwards.

Models used: tests by a model that no record names, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
