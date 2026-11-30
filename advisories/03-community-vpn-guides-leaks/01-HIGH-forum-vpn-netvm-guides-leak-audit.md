# VPN-GUIDES-01: Real-Life IP, DNS, IPv6, Boot-Race, and Flowtable Leaks in Common Qubes OS Forum VPN NetVM Setups

- **Threat-Model Classification:** **COMMUNITY VPN GUIDES** (paired with upstream R4.3 `qubes-core-agent-linux` fixes in [QSB-03](../01-in-qubes-threat-model-qsb/03-MEDIUM-qubes-firewall-stop-and-restart-ip-leak.md))
- **Date:** 2026-11-29
- **Audited Guides:** Qubes OS Forum Topics `19141` (WireGuard 4.2/4.3), `38632` (OpenVPN 4.2/4.3), `35168` (WireGuard netns killswitch), `19061` (Legacy ProxyVM)
- **Severity:** **HIGH** (real ISP IPv4/IPv6 & DNS query disclosure)
- **Full Technical Report:** [audit/phase2/vpn-netvm-leaks.md](../../audit/phase2/vpn-netvm-leaks.md)

## Confirmed Guide-Level Leak Vectors & Hardened Fixes

1. **Forum 19141 GUI "Limit outgoing" killswitch leaks DNS & ICMP in cleartext (HIGH):**
   - *Mechanism:* GUI rules keep `specialtarget=dns` and `icmp` allowed; late tunnel startup in `rc.local` or tunnel drops cause `qubes-setup-dnat-to-ns` to forward AppVM DNS and `qubes-firewall` `dsthost=` lookups out `eth0` to the ISP resolver.
   - *Hardened Fix:* Use CLI-only dom0 rules with zero `dns`/`icmp` allow rows:
     `qvm-firewall sys-vpn reset && qvm-firewall sys-vpn add accept dst4=<VPN_IP>/32 proto=udp dstports=<PORT> && qvm-firewall sys-vpn add drop && qvm-firewall sys-vpn del --rule-no 0`
2. **Forum 35168 WireGuard netns killswitch silently clobbered on uplink re-attach (HIGH):**
   - *Mechanism:* Restarting `sys-firewall` or changing `sys-vpn`'s netvm creates a fresh `eth0` in the init netns; `udev-qubes-network.rules` runs `setup-ip`, which executes `ip route replace default via <gw> dev eth0`, replacing `wg0` and leaking all IPv4 cleartext until reboot.
   - *Hardened Fix:* Run `qvm-service sys-vpn disable-default-route on` in dom0, add `nft add rule inet user-vpn forward-filter meta oifgroup 1 drop`, and read `PHYSICAL_IP`/`PHYSICAL_ROUTE` dynamically from `qubesdb-read`.
3. **IPv6 bypass on IPv4-only VPN tunnels across Guides 19141 & 38632 (HIGH):**
   - *Mechanism:* With IPv6 enabled upstream, Qubes ProxyVMs configure a native IPv6 default route, forwarding, and masquerade; `redirect-gateway def1` / IPv4-only `AllowedIPs` leak dual-stack Happy Eyeballs traffic via the real ISP IPv6 prefix.
   - *Hardened Fix:* Set `qvm-features sys-vpn ipv6 ''` in dom0 unless the VPN explicitly tunnels `::/0`, and enforce `inet` (dual-stack) `meta oifgroup 1 drop` in nftables.
4. **Forum 38632 systemd ordering unit uses lowercase `type=oneshot` + `sleep 2s` (MEDIUM):**
   - *Mechanism:* Systemd ignores lowercase `type=` (defaulting to `Type=simple`), so `qubes-network.service` enables `ip_forward=1` while the script sleeps 2 seconds before installing nftables killswitch rules.
   - *Hardened Fix:* Use `Type=oneshot`, `RemainAfterExit=yes`, `DefaultDependencies=no`, `Before=network-pre.target qubes-network.service qubes-network-uplink.service`, remove `sleep 2s`, and load rules atomically with `nft -f`.
5. **Flowtable offload bypasses late killswitch rules (MEDIUM — R4.3 `vif-route-qubes`):**
   - *Mechanism:* Established `vif -> eth0` TCP/UDP flows offloaded into `flowtable qubes-accel` skip `forward`/`postrouting` drop rules inserted afterwards.
   - *Hardened Fix:* Always run `conntrack -F` after loading/reloading killswitch rules inside `sys-vpn`.
6. **Legacy Forum 19061 `iptables -t nat -F PR-QBS` breaks on R4.3 (LOW):**
   - *Mechanism:* R4.3 uses nftables only; `PR-QBS` does not exist, causing `set -e` up-scripts to abort without installing VPN DNS DNAT.
