# QubesOS/qubes-core-agent-linux#705: drop unsolicited forwarding from uplinks (live test)

**Result: the PR does what it says on a live Qubes OS 4.3.2 system (bare metal), installed from the built RPMs.**
In a NetVM with emulated uplinks, the stock agent (`ip qubes` forward `policy accept`) forwarded unsolicited
packets from an uplink to an inner VPN-like interface, to a second NIC and to a container bridge. With the PR
these were dropped, while downstream qubes, a container bridge's outgoing traffic, an explicit
`custom-forward` rule and a NetworkManager "shared" (hotspot) connection still forwarded.

| Check (NetVM `e2e-l4-net`, 4 pings each) | Stock 4.3.48 | With #705 |
|---|---|---|
| uplink `isp0` -> inner interface `tun9` (10.200.0.2) | 4/4 replies | 0/4 |
| uplink `isp0` -> second NIC `wl0` (198.51.100.2) | 4/4 replies | 0/4 |
| uplink `isp0` -> docker-style bridge `br-l4` (10.88.0.2) | 4/4 replies | 0/4 |
| container on `br-l4` -> uplink | 4/4 | 4/4 |
| downstream qube (vif) -> uplink | 4/4 | 4/4 |
| explicit `custom-forward` accept uplink -> 10.200.0.2 | 4/4 | 4/4 |
| NM `ipv4.method shared` on veth `hs0`: group after `up` / client -> uplink | group 0 / 4/4 | group 3 / 4/4 |
| `ip qubes` forward chain | `policy accept` | `policy drop` + `iifgroup { 2, 3 } accept` + `iifgroup "default" meta iifkind "bridge" accept` |

## What was tested
- PR head tested: `64d6fd7d3c134fc6e35eb874ddad5a7198aa3a17`. The three runtime files
  (`network/qubes-ipv4.nft`, `network/qubes-ipv6.nft`, `network/qubes-nmhook`) are byte-identical in `main`
  and `release4.3`, so the commit was cherry-picked onto `v4.3.48` and built as
  `qubes-core-agent*-4.3.48-1.l4pr705.fc44` RPMs (installed files have the PR head blob hashes,
  `backport-equivalence.txt`). They were installed with `dnf upgrade` into a throwaway clone of
  `fedora-44-xfce` (`logs/template-install.txt`); "before" uses the stock signed 4.3.48 packages.
- Emulation inside the throwaway NetVM (netvm none, `network-manager` service on): `isp0`, `wl0`, `tun9` are veth
  pairs into network namespaces; `br-l4` is a Linux bridge with a veth into a "container" namespace; the hotspot
  is a NetworkManager connection with `ipv4.method shared` on veth `hs0` (NM 1.56.1, dnsmasq 2.92). A client qube
  behind the NetVM checks the downstream path. Script: `logs/s705.sh`.
- Environment: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, VM kernel 6.18.66-2, KSM off, dom0 boot_id `ef0697c8`).
  The stock run was also done on the nested lab with the same result (`logs/nested-lab-stock-run.txt`; there
  the per-destination `tcpdump` counts also show the 4 requests arriving).
- The "requests seen at destination" column in the bare-metal logs reads 0 in all rows, including the
  successful ones: the capture in the destination namespace did not record on that host, so only the ping
  replies are used above.

## Not covered
- A real Wi-Fi hotspot, real Docker/Podman, and real VPN tunnels (`wg0`/`tun0`): emulated with veth, bridge and
  namespaces as above. IPv6 forwarding (the same change in `qubes-ipv6.nft`) was not exercised with traffic.
- Inbound `docker -p` port forwards from an uplink now need a `custom-forward` rule (stated in the PR); not run.
