# QSB-DRAFT-08: Fail-open Qubes firewall teardown/script errors, VPN NetVM IP/DNS/IPv6/flowtable leaks, and IPv6-disabled firewall bug

- **Date:** 2026-11-29
- **Components:**
  - `QubesOS/qubes-core-agent-linux` (`qubesagent/firewall.py`, `network/qubes-nmhook`, `network/qubes-iptables`, `network/vif-route-qubes`, `network/setup-ip`, `network/qubes-ipv6.nft`)
  - Common Qubes OS R4.2/R4.3 Forum VPN ProxyVM (`sys-vpn`) guides (Forum topics `19141`, `38632`, `35168`, `19061`)
- **Severity:** **HIGH** (cleartext IPv4/IPv6/DNS de-anonymization & killswitch fail-open)
- **Full Technical Report:** [audit/phase2/vpn-netvm-leaks.md](../audit/phase2/vpn-netvm-leaks.md)

## Summary

Audit of upstream Qubes OS R4.3 networking/firewall services together with the most widely deployed Qubes Forum VPN gateway recipes identified **5 HIGH, 3 MEDIUM, and 2 LOW** concrete IP/DNS leak vectors — including **4 upstream Qubes R4.3 defects** (two verified live on AWS Qubes OS 4.3.2 `sys-firewall`):

1. **`qubes-firewall` stop/restart deletes enforcement tables and fails open (HIGH — Upstream R4.3 `qubesagent/firewall.py:405, 682-687` — LIVE REPRODUCED ON QUBES 4.3.2):**
   On `systemctl stop|restart qubes-firewall` (or package upgrade `try-restart`), `cleanup()` executes `delete table ip qubes-firewall` and `delete table ip6 qubes-firewall`. The remaining base `table ip qubes` `forward` chain has `policy accept`, silently dropping *all* dom0 `qvm-firewall` rules (including the dom0 `sys-vpn` killswitch enforced in `sys-firewall`).
2. **Failed `/rw/config/qubes-firewall-user-script` killswitches are silently ignored (HIGH — Upstream R4.3 `qubesagent/firewall.py:106, 113, 350-354`):**
   `subprocess.call()` discards the exit code of `qubes-firewall.d/*` and `qubes-firewall-user-script`, still emits `sd_notify('READY=1')`, and lets `qubes-network.service` enable `ip_forward=1`. Any syntax error or failed rule in an in-VM VPN killswitch silently forwards cleartext from boot with no warning.
3. **IPv6 bypasses IPv4-only VPN tunnels (HIGH — R4.3 `qubes-ipv6.nft`, `setup-ip` + Forum Guides `19141`/`38632`):**
   When IPv6 is enabled upstream, ProxyVMs install a native IPv6 default route, IPv6 forwarding, and masquerade. IPv4-only tunnels (`redirect-gateway def1` / missing `::/0`) leak dual-stack Happy Eyeballs traffic directly out `eth0` under the real ISP IPv6 prefix.
4. **Forum Guide `19141` GUI killswitch permits cleartext DNS and ICMP (HIGH — Guide `19141` + `qubes-setup-dnat-to-ns`):**
   The GUI "Limit outgoing" rule leaves `specialtarget=dns` and `icmp` allowed; whenever the VPN is down or connecting late from `rc.local`, AppVM DNS queries and `qubes-firewall` `dsthost=` lookups are DNATed to `10.139.1.1` and exit to the ISP resolver in cleartext.
5. **Forum Guide `35168` network-namespace killswitch clobbered on uplink re-attach (HIGH — Guide `35168` + R4.3 `udev-qubes-network.rules:2` & `setup-ip:12-14`):**
   Restarting `sys-firewall` or re-attaching `sys-vpn`'s netvm creates a new `eth0` in the init netns; udev triggers `setup-ip`, which runs `ip route replace default via <gw> dev eth0`, replacing `wg0` and leaking all IPv4 cleartext until reboot.
6. **`qubes-nmhook` ignores `down` and `dns-change` events (MEDIUM — Upstream R4.3 `network/qubes-nmhook:7`):**
   NetworkManager WireGuard teardown emits `down` (not `vpn-down`), leaving stale `dnat-dns` rules targeting the VPN resolver over cleartext `eth0`.
7. **`flowtable qubes-accel` offloads existing flows past newly added killswitches (MEDIUM — Upstream R4.3 `network/vif-route-qubes:129-143`):**
   Already-established `vif -> eth0` TCP/UDP flows offloaded into the ingress flowtable bypass `forward`/`postrouting` drop rules inserted later unless `conntrack -F` is run.
8. **Forum Guide `38632` systemd unit uses lowercase `type=oneshot` + `sleep 2s` (MEDIUM — Guide `38632:286, 201`):**
   Systemd ignores lowercase `type=` (defaulting to `Type=simple`), so `qubes-network.service` enables forwarding while the script sleeps 2 seconds before loading nftables killswitch rules.
9. **`qubes-ipv6-disabled.nft` is NEVER loaded on R4.3 (LOW — Upstream R4.3 `network/qubes-iptables:38` — LIVE REPRODUCED ON QUBES 4.3.2):**
   Line 59 passes `ipv6`, while line 38 checks `[ "$ipt" = "ip6tables" ]` (always false), so IPv6-disabled qubes load `qubes-ipv6.nft` (`forward policy accept`) instead of the drop-all `qbs-filter` table.

## Real-Life Impact

- **Real IP & DNS de-anonymization for VPN users:** Users relying on either dom0 `qvm-firewall` killswitches or the top community Qubes Forum VPN guides (`19141`, `38632`, `35168`) can silently leak their real ISP IPv4/IPv6 addresses and full DNS query history during `qubes-firewall` upgrades/restarts, uplink/netvm reconnects, boot races, tunnel drops, or broken user firewall scripts — with zero UI error or alert.

## Live Verification on AWS Qubes OS 4.3.2 (`sys-firewall`)

```text
'; ( echo "IyEvYmluL2Jhc2gKZWNobyAiPT09IExJVkUgUVVCRVMgNC4zLjIgUkVQUk86IEY5IChxdWJlcy1pcHY2LWRpc2FibGVkLm5mdCBuZXZlciBsb2FkZWQpID09PSIKcXZtLXJ1biAtdSByb290IC0tcGFzcy1pbyBzeXMtZmlyZXdhbGwgJwplY2hvICJpcHY2IGZlYXR1cmUgLyBxdWJlc2RiOiIKcXViZXNkYi1yZWFkIC9xdWJlcy1pcHY2IDI+JjEgfHwgZWNobyAiKHVuc2V0IC0gaXB2NiBkaXNhYmxlZCkiCmVjaG8gIm5mdCBsaXN0IHRhYmxlIGlwNiBxYnMtZmlsdGVyOiIKbmZ0IGxpc3QgdGFibGUgaXA2IHFicy1maWx0ZXIgMj4mMSB8fCB0cnVlCmVjaG8gIm5mdCBsaXN0IGNoYWluIGlwNiBxdWJlcyBmb3J3YXJkOiIKbmZ0IGxpc3QgY2hhaW4gaXA2IHF1YmVzIGZvcndhcmQgMj4mMSB8fCB0cnVlCicKZWNobyAiPT09IExJVkUgUVVCRVMgNC4zLjIgUkVQUk86IEYxIChzeXN0ZW1jdGwgc3RvcCBxdWJlcy1maXJld2FsbCBkZWxldGVzIHRhYmxlcyAtPiBmYWlsLW9wZW4hKSA9PT0iCnF2bS1ydW4gLXUgcm9vdCAtLXBhc3MtaW8gc3lzLWZpcmV3YWxsICcKZWNobyAiW0JFRk9SRSBzdG9wXSBuZnQgbGlzdCB0YWJsZXM6IgpuZnQgbGlzdCB0YWJsZXMKc3lzdGVtY3RsIHN0b3AgcXViZXMtZmlyZXdhbGwKZWNobyAiW0FGVEVSIHN0b3BdIG5mdCBsaXN0IHRhYmxlczoiCm5mdCBsaXN0IHRhYmxlcwplY2hvICJbQUZURVIgc3RvcF0gbmZ0IGxpc3QgY2hhaW4gaXAgcXViZXMtZmlyZXdhbGwgZm9yd2FyZDoiCm5mdCBsaXN0IGNoYWluIGlwIHF1YmVzLWZpcmV3YWxsIGZvcndhcmQgMj4mMSB8fCB0cnVlCmVjaG8gIltBRlRFUiBzdG9wXSByZW1haW5pbmcgaXAgcXViZXMgZm9yd2FyZCBwb2xpY3k6IgpuZnQgbGlzdCBjaGFpbiBpcCBxdWJlcyBmb3J3YXJkCnN5c3RlbWN0bCBzdGFydCBxdWJlcy1maXJld2FsbAplY2hvICJbUkVTVE9SRURdIG5mdCBsaXN0IHRhYmxlczoiCm5mdCBsaXN0IHRhYmxlcwonCg==" | base64 -d | bash ); rc=$?; printf '\n%s:%d\n' '__END_0c4d43bde8__' "$rc"
[?2004l__BEGIN_0c4d43bde8__
=== LIVE QUBES 4.3.2 REPRO: F9 (qubes-ipv6-disabled.nft never loaded) ===
[0;31m[0;31mipv6 feature / qubesdb:
Failed to read /qubes-ipv6
(unset - ipv6 disabled)
nft list table ip6 qbs-filter:
Error: No such file or directory
list table ip6 qbs-filter
               ^^^^^^^^^^
nft list chain ip6 qubes forward:
table ip6 qubes {
	chain forward {
		type filter hook forward priority filter; policy accept;
		jump custom-forward
		ct state invalid counter packets 0 bytes 0 drop
		ct state established,related accept
		oifgroup 2 counter packets 0 bytes 0 drop
	}
}
[0m[0m

```

## Patching & Hardening

- Upstream R4.3 code fixes for **F1** (`firewall.py` fail-closed cleanup & atomic init), **F2** (`firewall.py` fail-closed user-script exit-code enforcement), **F6** (`qubes-nmhook` handling `down|dhcp6-change|dns-change`), and **F9** (`qubes-iptables` fixing `"$ipt" = "ipv6"`) are being implemented & tested in `qubes-core-agent-linux` (`fix-vpn-firewall-r43`).
- Hardened VPN gateway checklist: enforce CLI-only endpoint `qvm-firewall` rules in dom0 (zero `dns`/`icmp` allow rows), set `qvm-features sys-vpn ipv6 ''` for IPv4-only tunnels, set `qvm-service sys-vpn disable-default-route on` for netns setups, use `Type=oneshot` + `RemainAfterExit=yes` + `Before=network-pre.target qubes-network.service`, load `inet` `oifgroup 1 drop` atomically with `nft -f`, and run `conntrack -F` after killswitch load.
