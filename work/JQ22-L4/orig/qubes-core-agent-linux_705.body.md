Drops unsolicited forwarding from untrusted uplinks by default while keeping downstream qubes, container bridges, and NetworkManager hotspots working in a single base chain.

Follow-up to the discussion in QubesOS/qubes-issues#11320 (and #702).

### Change

- Switch `table ip/ip6 qubes` `chain forward` (`network/qubes-ipv4.nft`, `network/qubes-ipv6.nft`) from `policy accept` to `policy drop`. This blocks unsolicited forwarding between physical NICs (e.g. Ethernet <-> Wi-Fi in `sys-net`), from uplinks into VPN/container interfaces, and from untrusted VPN peers back to the uplink.
- After `custom-forward`, `ct state related,established accept`, and `oifgroup 2 drop`, accept forwarding only from:
  - `iifgroup 2`: downstream `vif*` qubes (still filtered per-VM by `qubes-firewall`).
  - `iifgroup 3`: NetworkManager `shared` hotspot interfaces, managed in `network/qubes-nmhook` via D-Bus `GetAppliedConnection(0)` on `up`/`reapply` and reset to `group 0` on `down` or mode change.
  - `iifgroup 0 meta iifkind "bridge"`: local container/VM bridges (`docker0`, `br-*`, `podman*`, `virbr0`) from the first packet without udev races.

*(Note: external inbound `docker -p` port-forwards arriving on an uplink now require an explicit `custom-forward` rule, matching `custom-input`.)*

Fixes QubesOS/qubes-issues#11320

Written with AI assistance.
