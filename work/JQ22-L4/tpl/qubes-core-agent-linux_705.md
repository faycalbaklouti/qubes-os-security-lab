Drops unsolicited forwarding from untrusted uplinks by default while keeping downstream qubes, container bridges, and NetworkManager hotspots working in a single base chain.

Follow-up to the discussion in QubesOS/qubes-issues#11320 (and #702).

### Change

- Switch `table ip/ip6 qubes` `chain forward` (`network/qubes-ipv4.nft`, `network/qubes-ipv6.nft`) from `policy accept` to `policy drop`. This blocks unsolicited forwarding between physical NICs (e.g. Ethernet <-> Wi-Fi in `sys-net`), from uplinks into VPN/container interfaces, and from untrusted VPN peers back to the uplink.
- After `custom-forward`, `ct state related,established accept`, and `oifgroup 2 drop`, accept forwarding only from:
  - `iifgroup 2`: downstream `vif*` qubes (still filtered per-VM by `qubes-firewall`).
  - `iifgroup 3`: NetworkManager `shared` hotspot interfaces, managed in `network/qubes-nmhook` via D-Bus `GetAppliedConnection(0)` on `up`/`reapply` and reset to `group 0` on `down` or mode change.
  - `iifgroup 0 meta iifkind "bridge"`: local container/VM bridges (`docker0`, `br-*`, `podman*`, `virbr0`) from the first packet without udev races.

*(Note: external inbound `docker -p` port-forwards arriving on an uplink now require an explicit `custom-forward` rule, matching `custom-input`.)*

### Tested

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6), with this commit built into `qubes-core-agent` 4.3.48 RPMs and installed in a Fedora 44 template clone. The three changed files are the same in `main` and `release4.3`, so they are identical to this head ([backport-equivalence.txt](@@LOG QubesOS__qubes-core-agent-linux__705 backport-equivalence.txt@@)). Inside the NetVM, veth pairs and network namespaces stood in for the uplink, a second NIC, a VPN-like inner interface, a container bridge and a NetworkManager hotspot.

| Forwarding through the NetVM (4 pings each) | Stock 4.3.48 | With this PR |
|---|---|---|
| Uplink -> VPN-like inner interface (unsolicited) | 4/4 | 0/4 |
| Uplink -> second NIC (unsolicited) | 4/4 | 0/4 |
| Uplink -> container bridge (unsolicited) | 4/4 | 0/4 |
| Downstream qube -> uplink | 4/4 | 4/4 |
| Container on the bridge -> uplink | 4/4 | 4/4 |
| Uplink -> inner interface with an explicit `custom-forward` rule | 4/4 | 4/4 |
| NetworkManager `shared` client -> uplink | 4/4 (group 0) | 4/4 (`qubes-nmhook` set group 3, back to 0 on down) |

```
# stock 4.3.48
uplink(isp0) -> VPN/inner iface 10.200.0.2:                    4 packets transmitted, 4 received, 0% packet loss, time 1514ms requests seen at destination: 0 
# with this PR
uplink(isp0) -> VPN/inner iface 10.200.0.2:                    4 packets transmitted, 0 received, 100% packet loss, time 1515ms requests seen at destination: 0 
hs0 group after up: 3
```

Real Wi-Fi, Docker and VPN tunnels were emulated, not used. The `requests seen at destination` counter in the traces didn't work in this setup (it reads 0 even when replies came back), so the ping results are what counts. GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3156073859). Full logs, including the template install: [proof](@@PROOF QubesOS__qubes-core-agent-linux__705@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-agent-linux__705 | Before: | Before: stock qubes-core-agent 4.3.48 NetVM@@

@@FOLD QubesOS__qubes-core-agent-linux__705 | After: | After: qubes-core-agent 4.3.48 with this PR (same steps)@@

Fixes QubesOS/qubes-issues#11320

Written with AI assistance.
