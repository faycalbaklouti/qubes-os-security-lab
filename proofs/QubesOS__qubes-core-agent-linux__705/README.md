# qubes-core-agent-linux#705, earlier head `64d6fd7d`: forwarding from a net qube's uplinks, stock and patched

On bare-metal Qubes OS 4.3.2, a net qube with the stock agent 4.3.48 forwarded unsolicited pings from its uplink to an inner VPN-like interface, to a second NIC and to a container bridge. With head `64d6fd7d` of the pull request installed, the same pings got no reply. Downstream qubes, outgoing traffic from a container bridge, an explicit `custom-forward` rule and a NetworkManager "shared" (hotspot) connection still forwarded. The uplinks were emulated inside one net qube, and the agent was installed from built RPMs.

[QubesOS/qubes-core-agent-linux#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) is open on 18 December 2026. It was revised on 16 December 2026 to head `f63ea85c`, and its description now links the [record of that revision](../QubesOS__qubes-core-agent-linux__705-v3/README.md) as its test.

## Result

| Check | Stock 4.3.48 | With #705 |
|---|---|---|
| uplink `isp0` -> inner interface `tun9` (10.200.0.2) | **4/4 replies** | 0/4 |
| uplink `isp0` -> second NIC `wl0` (198.51.100.2) | **4/4 replies** | 0/4 |
| uplink `isp0` -> docker-style bridge `br-l4` (10.88.0.2) | **4/4 replies** | 0/4 |
| container on `br-l4` -> uplink (regression) | 4/4 | 4/4 |
| downstream qube (vif) -> uplink (regression) | 4/4 | 4/4 |
| explicit `custom-forward` accept uplink -> 10.200.0.2 (regression) | 4/4 | 4/4 |
| hotspot (NM `ipv4.method shared` on veth `hs0`): interface group after `up` | 0 | 3 |
| hotspot client -> uplink (regression) | 4/4 | 4/4 |
| `ip qubes` forward chain | `policy accept` | `policy drop`, two accept rules (below) |

The two accept rules under `policy drop` are `iifgroup { 2, 3 } accept` and `iifgroup "default" meta iifkind "bridge" accept`.

Raw logs: [`logs/before-stock.txt`](logs/before-stock.txt) for the stock agent and [`logs/after-pr705.txt`](logs/after-pr705.txt) for the PR. [`traces.md`](traces.md) groups the same traces by run in folded blocks.

## How it was tested

Tested PR head: `64d6fd7d3c134fc6e35eb874ddad5a7198aa3a17`. The three changed runtime files are byte-identical in `main` and `release4.3`:

- `network/qubes-ipv4.nft`
- `network/qubes-ipv6.nft`
- `network/qubes-nmhook`

So the commit was cherry-picked onto `v4.3.48` and built as `qubes-core-agent*-4.3.48-1.l4pr705.fc44` RPMs. The installed files have the blob hashes of the PR head ([`backport-equivalence.txt`](backport-equivalence.txt)). The RPMs went into a throwaway clone of `fedora-44-xfce` with `dnf upgrade`. The install log is [`logs/template-install.txt`](logs/template-install.txt). The "before" runs use the stock signed 4.3.48 packages.

The uplinks are emulated inside one throwaway net qube, which has `netvm` set to none and the `network-manager` service on. In the logs its name ends in `l4-net`.

- The uplink, the second NIC and the inner interface of the table are veth pairs into network namespaces.
- `br-l4` is a Linux bridge with a veth into a "container" namespace.
- The hotspot is a NetworkManager connection with `ipv4.method shared` on the veth `hs0` (NM 1.56.1, dnsmasq 2.92).
- A client qube behind the net qube checks the downstream path.

The script is [`logs/s705.sh`](logs/s705.sh).

## Environment

The host is bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and qube kernel 6.18.66-2 (dom0 boot_id `ef0697c8`). KSM was off, and the test measures pass or fail, not a timing or memory figure.

A second stock run on Qubes OS 4.3.2 nested under KVM gave the same result ([`logs/nested-lab-stock-run.txt`](logs/nested-lab-stock-run.txt)). There the per-destination `tcpdump` counts also show the 4 requests arriving.

In the bare-metal logs the column "requests seen at destination" reads 0 in every row, including the successful ones. The capture in the destination namespace did not record on that host, so the table above uses only the ping replies.

## Not covered

- A real Wi-Fi hotspot, real Docker or Podman and real VPN tunnels (`wg0`, `tun0`) were not used. Veth pairs, a bridge and namespaces emulate them.
- IPv6 forwarding was not exercised with traffic. The PR changes `qubes-ipv6.nft` the same way.
- Inbound `docker -p` port forwards from an uplink now need a `custom-forward` rule, as the PR states. That case was not run.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
