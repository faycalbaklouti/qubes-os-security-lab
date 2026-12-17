Qube DNS queries through a Fedora VPN ProxyVM using NetworkManager fail or miss the tunnel resolver when `qubes-setup-dnat-to-ns` picks stale or fallback `10.139.1.x` uplink entries from `systemd-resolved`, and disconnecting a WireGuard connection leaves `dnat-dns` pointing at the dead tunnel resolver (`QubesOS/qubes-issues#9582`).

With `rc-manager=file` (`30-qubes.conf`), `systemd-resolved` runs in `ResolvConfMode=foreign` and mirrors `/etc/resolv.conf` asynchronously into `ifindex 0`. Because `get_dns_resolved()` prefers `ifindex 0` whenever present (`59736122`), two things go wrong for NetworkManager VPN qubes: if `qubes-nmhook` runs before `systemd-resolved` reloads `/etc/resolv.conf`, `ifindex 0` still holds `eth0`'s `10.139.1.1` and `10.139.1.2`, and even after `/etc/resolv.conf` settles, NetworkManager merges `eth0`'s `10.139.1.x` behind a single-DNS VPN so `10.139.1.2` is DNATed to `10.139.1.1` instead of the VPN DNS server. In non-foreign mode without global DNS, `Manager.DNS` also returns all links in hash-table order rather than filtering for the active `DefaultRoute` link. Finally, `qubes-nmhook` does not run on `down` or `dns-change`, so `nmcli connection down` on a native WireGuard interface never restores `dnat-dns`.

Ignore `ifindex 0` when `ResolvConfMode == "foreign"` and per-link DNS exists (preserving `59736122` when `ResolvConfMode != "foreign"`), prefer per-link entries whose `org.freedesktop.resolve1.Link` has `DefaultRoute` and unicast DNS scope (`ScopesMask & 1`), fall back to `/etc/resolv.conf` when no per-link DNS exists, and run `qubes-nmhook` on `down` and `dns-change`. Note: `network/qubes-nmhook` has a one-line context overlap with open PR `#705` (`$2` vs `$action`), while `network/qubes-setup-dnat-to-ns` merges cleanly with `#711`; happy to rebase whichever lands second.

Tested on Qubes OS 4.3.2 (nested lab under KVM, KSM on at L0; Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41`) across a 3-qube chain (`client -> fedora-44-xfce vpn-proxy -> upstream`) with a full-tunnel NetworkManager WireGuard link (`wg0`, `AllowedIPs = 0.0.0.0/0`), comparing stock `4.3.48-1.fc44` RPMs against `4.3.48` plus this commit built and installed as RPMs (the touched files are identical on `main` and `release4.3`).

| Downstream `client` DNS queries (`@10.139.1.1`, `@10.139.1.2`) | Stock `4.3.48-1.fc44` | `4.3.48` + this commit |
|---|---|---|
| 1. Full-tunnel 1-DNS VPN (`10.64.0.1`, default `foreign` mode) | `10.139.1.2 -> 10.139.1.1`; `@10.139.1.2` times out (`wg0`: `> 10.139.1.1.53`) | Both map to `10.64.0.1`; both resolve `A 10.64.0.99` over `wg0` |
| 2. Full-tunnel 2-DNS VPN (`10.64.0.1, 10.64.0.3`, stale `/etc/resolv.conf` race) | Keeps `10.139.1.1/2`; both queries time out (`wg0`: `> 10.139.1.1.53` / `.2.53`) | Maps to `10.64.0.1` and `10.64.0.3`; both resolve (`10.64.0.99`, `10.64.0.98`) |
| 3. `nmcli connection down wg0` -> cleartext fallback | Stuck on `10.64.0.1`; `@10.139.1.1` times out (`eth0`: `> 10.64.0.1.53`) | Restores `10.139.1.1/2`; both resolve `A 198.51.100.99` over `eth0` |

Key lines from the live `wg0` and `eth0` captures:

```text
# Stock 4.3.48-1.fc44:
# Scenario 1 (1-DNS VPN 10.64.0.1):
DNS query @10.139.1.2 vpn1-secondary.example -> FAILED (TimeoutError: timed out)
00:58:01.009882 IP 10.64.0.2.59183 > 10.139.1.1.53: 4660+ A? vpn1-secondary.example. (40)
# Scenario 2 (2-DNS VPN 10.64.0.1, 10.64.0.3 before /etc/resolv.conf reload):
DNS query @10.139.1.1 vpn2a.example -> FAILED (TimeoutError: timed out)
DNS query @10.139.1.2 vpn2b.example -> FAILED (TimeoutError: timed out)
# Scenario 3 (after nmcli connection down wg0):
DNS query @10.139.1.1 fallback.example -> FAILED (TimeoutError: timed out)
00:58:23.800889 IP 10.137.0.25.38024 > 10.64.0.1.53: 4660+ A? fallback.example. (34)

# 4.3.48 + this commit:
DNS query @10.139.1.1 vpn1-primary.example -> A 10.64.0.99 [OK]
DNS query @10.139.1.2 vpn1-secondary.example -> A 10.64.0.99 [OK]
DNS query @10.139.1.1 vpn2a.example -> A 10.64.0.99 [OK]
DNS query @10.139.1.2 vpn2b.example -> A 10.64.0.98 [OK]
DNS query @10.139.1.1 fallback.example -> A 198.51.100.99 [OK]
DNS query @10.139.1.2 fallback.example -> A 198.51.100.99 [OK]
```

All `39` `qubesagent` unit tests (`4` new `TestSetupDnatResolved` tests covering foreign default-route VPN, multi-link stub mode, non-foreign global `ifindex 0`, and `/etc/resolv.conf` fallback), `shellcheck`, and `pylint --errors-only` pass. Not live-tested as a `.deb` package on a Debian ProxyVM (where `systemd-resolved` is off by default and `get_dns_resolv_conf()` is used) or for IPv6 DNS DNAT. Full logs and `.pcap` captures: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/762446f8b237f06c1d22a34c4f78cea6cf181740/proofs/QubesOS__qubes-core-agent-linux__dnat-dns-default-route-9582/README.md)

<details>
<summary>Before: stock 4.3.48-1.fc44 RPMs across Scenarios 1-3 (wg0 and eth0 tcpdump)</summary>

```text
==================================================================
=== PHASE: before ===
==================================================================
DATE_UTC=2026-12-13T00:57:53Z
DOM0_HOST=dom0 DOM0_BOOT_ID=d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7 (nested lab on KVM, KSM on at L0)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-agent-networking-4.3.48-1.fc44.noarch
qubes-core-agent-network-manager-4.3.48-1.fc44.noarch
NetworkManager-1.56.1-2.fc44.x86_64
systemd-resolved-259.10-1.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
tcpdump-4.99.6-3.fc44.x86_64
rpm -V: []

--- SCENARIO 1 (before): Full-tunnel 1-DNS WireGuard VPN (10.64.0.1, ResolvConfMode=foreign default) ---
[resolvectl status]
Global
  resolv.conf mode: foreign
       DNS Servers: 10.64.0.1 10.139.1.1 10.139.1.2
Link 2 (eth0)
    Current Scopes: none
     Default Route: no
Link 3 (vif10.0)
    Current Scopes: none
     Default Route: no
Link 15 (wg0)
    Current Scopes: DNS
       DNS Servers: 10.64.0.1
     Default Route: yes
[nft list chain ip qubes dnat-dns]
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.1 tcp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.2 udp dport 53 dnat to 10.139.1.1
		ip daddr 10.139.1.2 tcp dport 53 dnat to 10.139.1.1
	}
}
Running as unit: if5-td-wg.service; invocation ID: 8366dd0a8594407b9238f89d09238594
DNS query @10.139.1.1 vpn1-primary.example -> A 10.64.0.99 [OK]
DNS query @10.139.1.2 vpn1-secondary.example -> FAILED (TimeoutError: timed out)
[tcpdump on wg0]
00:58:00.947227 IP 10.64.0.2.60327 > 10.64.0.1.53: 4660+ A? vpn1-primary.example. (38)
00:58:00.961575 IP 10.64.0.1.53 > 10.64.0.2.60327: 4660* 1/0/0 A 10.64.0.99 (54)
00:58:01.009882 IP 10.64.0.2.59183 > 10.139.1.1.53: 4660+ A? vpn1-secondary.example. (40)

--- SCENARIO 2 (before): Full-tunnel 2-DNS VPN (10.64.0.1, 10.64.0.3) with stale/unupdated /etc/resolv.conf (#9582 race) ---
[resolvectl status]
Global
  resolv.conf mode: foreign
       DNS Servers: 10.139.1.1 10.139.1.2
Link 2 (eth0)
    Current Scopes: DNS
       DNS Servers: 10.139.1.1 10.139.1.2
     Default Route: no
Link 3 (vif10.0)
    Current Scopes: none
     Default Route: no
Link 15 (wg0)
    Current Scopes: DNS
       DNS Servers: 10.64.0.1 10.64.0.3
     Default Route: yes
[nft list chain ip qubes dnat-dns]
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 10.139.1.1
		ip daddr 10.139.1.1 tcp dport 53 dnat to 10.139.1.1
		ip daddr 10.139.1.2 udp dport 53 dnat to 10.139.1.2
		ip daddr 10.139.1.2 tcp dport 53 dnat to 10.139.1.2
	}
}
Running as unit: if5-td-wg.service; invocation ID: f14db270053b4fd385519b6b11052e5b
DNS query @10.139.1.1 vpn2a.example -> FAILED (TimeoutError: timed out)
DNS query @10.139.1.2 vpn2b.example -> FAILED (TimeoutError: timed out)
[tcpdump on wg0]
00:58:08.046441 IP 10.64.0.2.50392 > 10.139.1.1.53: 4660+ A? vpn2a.example. (31)
00:58:10.106597 IP 10.64.0.2.35205 > 10.139.1.2.53: 4660+ A? vpn2b.example. (31)
00:58:12.652187 IP 10.64.0.1.53 > 10.64.0.2.45791: 23812* 1/0/0 A 10.64.0.99 (58)
00:58:12.659980 IP 10.64.0.1.53 > 10.64.0.2.45791: 45082* 1/0/0 A 10.64.0.99 (58)
00:58:12.680801 IP 10.64.0.1.53 > 10.64.0.2.37560: 21601* 1/0/0 A 10.64.0.99 (106)
00:58:12.710711 IP 10.64.0.1.53 > 10.64.0.2.48100: 29632* 1/0/0 A 10.64.0.99 (56)

--- SCENARIO 3 (before): WireGuard VPN disconnect (nmcli connection down wg0) -> cleartext upstream DNS ---
Connection 'wg0' successfully deactivated (D-Bus active path: /org/freedesktop/NetworkManager/ActiveConnection/64)
[nft list chain ip qubes dnat-dns after nmcli connection down wg0]
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.1 tcp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.2 udp dport 53 dnat to 10.139.1.1
		ip daddr 10.139.1.2 tcp dport 53 dnat to 10.139.1.1
	}
}
Running as unit: if5-td-eth.service; invocation ID: ae30dcebdb1b408894d4efdce47f24b0
DNS query @10.139.1.1 fallback.example -> FAILED (TimeoutError: timed out)
DNS query @10.139.1.2 fallback.example -> A 198.51.100.99 [OK]
[tcpdump on eth0]
00:58:23.800889 IP 10.137.0.25.38024 > 10.64.0.1.53: 4660+ A? fallback.example. (34)
00:58:25.870755 IP 10.137.0.25.49029 > 10.139.1.1.53: 4660+ A? fallback.example. (34)
00:58:25.876583 IP 10.139.1.1.53 > 10.137.0.25.49029: 4660* 1/0/0 A 198.51.100.99 (50)
Connection 'wg0' (29455c0e-ed88-4933-bc20-d54b82ce1d60) successfully deleted.
```

</details>

<details>
<summary>After: 4.3.48 + fix RPMs across Scenarios 1-3 (wg0 and eth0 tcpdump)</summary>

```text
==================================================================
=== PHASE: after ===
==================================================================
DATE_UTC=2026-12-13T00:58:35Z
DOM0_HOST=dom0 DOM0_BOOT_ID=d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7 (nested lab on KVM, KSM on at L0)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-agent-networking-4.3.48-1.if5.fc44.noarch
qubes-core-agent-network-manager-4.3.48-1.if5.fc44.noarch
NetworkManager-1.56.1-2.fc44.x86_64
systemd-resolved-259.10-1.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
tcpdump-4.99.6-3.fc44.x86_64
rpm -V: []

--- SCENARIO 1 (after): Full-tunnel 1-DNS WireGuard VPN (10.64.0.1, ResolvConfMode=foreign default) ---
[resolvectl status]
Global
  resolv.conf mode: foreign
       DNS Servers: 10.64.0.1 10.139.1.1 10.139.1.2
Link 2 (eth0)
    Current Scopes: none
     Default Route: no
Link 3 (vif10.0)
    Current Scopes: none
     Default Route: no
Link 16 (wg0)
    Current Scopes: DNS
       DNS Servers: 10.64.0.1
     Default Route: yes
[nft list chain ip qubes dnat-dns]
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.1 tcp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.2 udp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.2 tcp dport 53 dnat to 10.64.0.1
	}
}
Running as unit: if5-td-wg.service; invocation ID: d9f28252cb5a4903b3bbc91802080cbe
DNS query @10.139.1.1 vpn1-primary.example -> A 10.64.0.99 [OK]
DNS query @10.139.1.2 vpn1-secondary.example -> A 10.64.0.99 [OK]
[tcpdump on wg0]
00:58:42.654161 IP 10.64.0.1.53 > 10.64.0.2.41241: 53547* 1/0/0 A 10.64.0.99 (58)
00:58:42.676759 IP 10.64.0.1.53 > 10.64.0.2.49509: 2167* 1/0/0 A 10.64.0.99 (106)
00:58:42.710135 IP 10.64.0.1.53 > 10.64.0.2.54376: 31345* 1/0/0 A 10.64.0.99 (56)
00:58:44.691662 IP 10.64.0.2.49899 > 10.64.0.1.53: 4660+ A? vpn1-primary.example. (38)
00:58:44.701575 IP 10.64.0.1.53 > 10.64.0.2.49899: 4660* 1/0/0 A 10.64.0.99 (54)
00:58:44.768001 IP 10.64.0.2.46782 > 10.64.0.1.53: 4660+ A? vpn1-secondary.example. (40)
00:58:44.777884 IP 10.64.0.1.53 > 10.64.0.2.46782: 4660* 1/0/0 A 10.64.0.99 (56)

--- SCENARIO 2 (after): Full-tunnel 2-DNS VPN (10.64.0.1, 10.64.0.3) with stale/unupdated /etc/resolv.conf (#9582 race) ---
[resolvectl status]
Global
  resolv.conf mode: foreign
       DNS Servers: 10.139.1.1 10.139.1.2
Link 2 (eth0)
    Current Scopes: DNS
       DNS Servers: 10.139.1.1 10.139.1.2
     Default Route: no
Link 3 (vif10.0)
    Current Scopes: none
     Default Route: no
Link 16 (wg0)
    Current Scopes: DNS
       DNS Servers: 10.64.0.1 10.64.0.3
     Default Route: yes
[nft list chain ip qubes dnat-dns]
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.1 tcp dport 53 dnat to 10.64.0.1
		ip daddr 10.139.1.2 udp dport 53 dnat to 10.64.0.3
		ip daddr 10.139.1.2 tcp dport 53 dnat to 10.64.0.3
	}
}
Running as unit: if5-td-wg.service; invocation ID: 5503cf29dc12460faf52d8625dbff20e
DNS query @10.139.1.1 vpn2a.example -> A 10.64.0.99 [OK]
DNS query @10.139.1.2 vpn2b.example -> A 10.64.0.98 [OK]
[tcpdump on wg0]
00:58:51.458987 IP 10.64.0.2.49861 > 10.64.0.1.53: 4660+ A? vpn2a.example. (31)
00:58:51.468779 IP 10.64.0.1.53 > 10.64.0.2.49861: 4660* 1/0/0 A 10.64.0.99 (47)
00:58:51.521053 IP 10.64.0.2.50098 > 10.64.0.3.53: 4660+ A? vpn2b.example. (31)
00:58:51.527958 IP 10.64.0.3.53 > 10.64.0.2.50098: 4660* 1/0/0 A 10.64.0.98 (47)

--- SCENARIO 3 (after): WireGuard VPN disconnect (nmcli connection down wg0) -> cleartext upstream DNS ---
Connection 'wg0' successfully deactivated (D-Bus active path: /org/freedesktop/NetworkManager/ActiveConnection/68)
[nft list chain ip qubes dnat-dns after nmcli connection down wg0]
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 10.139.1.1
		ip daddr 10.139.1.1 tcp dport 53 dnat to 10.139.1.1
		ip daddr 10.139.1.2 udp dport 53 dnat to 10.139.1.2
		ip daddr 10.139.1.2 tcp dport 53 dnat to 10.139.1.2
	}
}
Running as unit: if5-td-eth.service; invocation ID: b441a0192df9430087fa050269d3a375
DNS query @10.139.1.1 fallback.example -> A 198.51.100.99 [OK]
DNS query @10.139.1.2 fallback.example -> A 198.51.100.99 [OK]
[tcpdump on eth0]
00:59:01.824795 IP 10.137.0.25.47797 > 10.139.1.1.53: 4660+ A? fallback.example. (34)
00:59:01.828372 IP 10.139.1.1.53 > 10.137.0.25.47797: 4660* 1/0/0 A 198.51.100.99 (50)
00:59:01.883843 IP 10.137.0.25.57579 > 10.139.1.2.53: 4660+ A? fallback.example. (34)
00:59:01.887498 IP 10.139.1.2.53 > 10.137.0.25.57579: 4660* 1/0/0 A 198.51.100.99 (50)
Connection 'wg0' (ce24e879-0475-44dc-968c-70426cd834f5) successfully deleted.
```

</details>

<details>
<summary>Stock RPM restore verification (rpm -V)</summary>

```text
=== RESTORE STOCK 4.3.48-1.fc44 RPMs IN e2e-if5-fw & VERIFY rpm -V ===
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-agent-networking-4.3.48-1.f########################################
qubes-core-agent-network-manager-4.3.4########################################
Cleaning up / removing...
qubes-core-agent-network-manager-4.3.4########################################
qubes-core-agent-networking-4.3.48-1.i########################################
qubes-core-agent-networking-4.3.48-1.fc44.noarch
qubes-core-agent-network-manager-4.3.48-1.fc44.noarch
rpm -V after restore: []
```

</details>

<details>
<summary>Unit tests (pre-fix failure, post-fix qubesagent suite), shellcheck, and pylint</summary>

```text
=== PRE-FIX UNIT TEST RUN FOR #9582 ===
test_00_trivial (qubesagent.test_tools.TestFilecopy.test_00_trivial) ... skipped "['qfile-agent', 'qfile-unpacker'] not built"
test_10_shadowed_by_mount (qubesagent.test_tools.TestFilecopy.test_10_shadowed_by_mount) ... skipped "['qfile-agent', 'qfile-unpacker'] not built"
test_00_foreign_mode_prefers_default_route_vpn_link (qubesagent.test_tools.TestSetupDnatResolved.test_00_foreign_mode_prefers_default_route_vpn_link) ... FAIL
test_01_stub_mode_multi_link_prefers_default_route (qubesagent.test_tools.TestSetupDnatResolved.test_01_stub_mode_multi_link_prefers_default_route) ... FAIL
test_02_non_foreign_global_dns_preserved (qubesagent.test_tools.TestSetupDnatResolved.test_02_non_foreign_global_dns_preserved) ... ok
test_03_foreign_mode_without_link_dns_reads_resolv_conf (qubesagent.test_tools.TestSetupDnatResolved.test_03_foreign_mode_without_link_dns_reads_resolv_conf) ... FAIL

======================================================================
FAIL: test_00_foreign_mode_prefers_default_route_vpn_link (qubesagent.test_tools.TestSetupDnatResolved.test_00_foreign_mode_prefers_default_route_vpn_link)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/srv/qubes-lab/runs/IF5/qubes-core-agent-linux/qubesagent/test_tools.py", line 187, in test_00_foreign_mode_prefers_default_route_vpn_link
    self.assertEqual(
AssertionError: Lists differ: [IPv4Address('10.64.0.1'), IPv4Address('10.139.1.1'), IPv4Address('10.139.1.2')] != [IPv4Address('10.64.0.1')]

First list contains 2 additional elements.
First extra element 1:
IPv4Address('10.139.1.1')

- [IPv4Address('10.64.0.1'), IPv4Address('10.139.1.1'), IPv4Address('10.139.1.2')]
+ [IPv4Address('10.64.0.1')]

======================================================================
FAIL: test_01_stub_mode_multi_link_prefers_default_route (qubesagent.test_tools.TestSetupDnatResolved.test_01_stub_mode_multi_link_prefers_default_route)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/srv/qubes-lab/runs/IF5/qubes-core-agent-linux/qubesagent/test_tools.py", line 208, in test_01_stub_mode_multi_link_prefers_default_route
    self.assertEqual(
AssertionError: Lists differ: [IPv4Address('10.139.1.1'), IPv4Address('10.139.1.2'), I[41 chars].8')] != [IPv4Address('<public-ip>'), IPv4Address('<public-ip>')]

First differing element 0:
IPv4Address('10.139.1.1')
IPv4Address('<public-ip>')

First list contains 2 additional elements.
First extra element 2:
IPv4Address('<public-ip>')

+ [IPv4Address('<public-ip>'), IPv4Address('<public-ip>')]
- [IPv4Address('10.139.1.1'),
-  IPv4Address('10.139.1.2'),
-  IPv4Address('<public-ip>'),
-  IPv4Address('<public-ip>')]

======================================================================
FAIL: test_03_foreign_mode_without_link_dns_reads_resolv_conf (qubesagent.test_tools.TestSetupDnatResolved.test_03_foreign_mode_without_link_dns_reads_resolv_conf)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/srv/qubes-lab/runs/IF5/qubes-core-agent-linux/qubesagent/test_tools.py", line 247, in test_03_foreign_mode_without_link_dns_reads_resolv_conf
    self.assertEqual(
AssertionError: Lists differ: [IPv4Address('10.139.1.1')] != [IPv4Address('<public-ip>')]

First differing element 0:
IPv4Address('10.139.1.1')
IPv4Address('<public-ip>')

- [IPv4Address('10.139.1.1')]
?               -----  ^ ^

+ [IPv4Address('<public-ip>')]
?                 ^ ^^^


----------------------------------------------------------------------
Ran 6 tests in 0.026s

FAILED (failures=3, skipped=2)

=== HEAD 33e5bd8291efcb875ee3d33ed9355a87732b794c ===
$ python3 -m unittest qubesagent/test_tools.py -v
test_00_trivial (qubesagent.test_tools.TestFilecopy.test_00_trivial) ... skipped "['qfile-agent', 'qfile-unpacker'] not built"
test_10_shadowed_by_mount (qubesagent.test_tools.TestFilecopy.test_10_shadowed_by_mount) ... skipped "['qfile-agent', 'qfile-unpacker'] not built"
test_00_foreign_mode_prefers_default_route_vpn_link (qubesagent.test_tools.TestSetupDnatResolved.test_00_foreign_mode_prefers_default_route_vpn_link) ... ok
test_01_stub_mode_multi_link_prefers_default_route (qubesagent.test_tools.TestSetupDnatResolved.test_01_stub_mode_multi_link_prefers_default_route) ... ok
test_02_non_foreign_global_dns_preserved (qubesagent.test_tools.TestSetupDnatResolved.test_02_non_foreign_global_dns_preserved) ... ok
test_03_foreign_mode_without_link_dns_reads_resolv_conf (qubesagent.test_tools.TestSetupDnatResolved.test_03_foreign_mode_without_link_dns_reads_resolv_conf) ... ok

----------------------------------------------------------------------
Ran 6 tests in 0.029s

OK (skipped=2)
$ shellcheck -x -e SC1117,SC1091 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))
shellcheck: exit 0 (0 warnings)
Importing OpenPGP key 0x7F3FADA4:
 UserID     : "Qubes OS Release 4.3 Signing Key"
 Fingerprint: F3FA3F99D6281F7B3A3E5E871C3D9B627F3FADA4
 From       : file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
The key was successfully imported.
Importing OpenPGP key 0x7F3FADA4:
 UserID     : "Qubes OS Release 4.3 Signing Key"
 Fingerprint: F3FA3F99D6281F7B3A3E5E871C3D9B627F3FADA4
 From       : file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
The key was successfully imported.
[ 1/22] Verify package files            100% | 416.0   B/s |  20.0   B |  00m00s
[ 2/22] Prepare transaction             100% | 800.0   B/s |  20.0   B |  00m00s
[ 3/22] Installing python-pip-wheel-0:2 100% | 611.8 MiB/s |   1.2 MiB |  00m00s
[ 4/22] Installing dbus-libs-1:1.16.4-2 100% |  70.0 MiB/s | 358.6 KiB |  00m00s
[ 5/22] Installing qubes-db-libs-0:4.3. 100% |  23.4 MiB/s |  24.0 KiB |  00m00s
[ 6/22] Installing mpdecimal-0:4.0.1-3. 100% | 106.8 MiB/s | 218.6 KiB |  00m00s
[ 7/22] Installing expat-0:2.9.0-1.fc44 100% |  20.2 MiB/s | 351.7 KiB |  00m00s
[ 8/22] Installing python3-libs-0:3.14. 100% | 265.3 MiB/s |  44.6 MiB |  00m00s
[ 9/22] Installing python3-0:3.14.10-2. 100% |   2.5 MiB/s |  30.4 KiB |  00m00s
[10/22] Installing python3-astroid-0:4. 100% | 201.3 MiB/s |   3.0 MiB |  00m00s
[11/22] Installing python3-dill-0:0.4.1 100% |  54.6 MiB/s |   1.1 MiB |  00m00s
[12/22] Installing python3-isort-0:7.0. 100% |  51.7 MiB/s | 847.8 KiB |  00m00s
[13/22] Installing python3-mccabe-0:0.7 100% |  40.7 MiB/s |  41.7 KiB |  00m00s
[14/22] Installing python3-platformdirs 100% | 118.9 MiB/s | 243.4 KiB |  00m00s
[15/22] Installing python3-tomlkit-0:0. 100% |  98.3 MiB/s | 503.2 KiB |  00m00s
[16/22] Installing python3-pylint-0:4.0 100% | 138.7 MiB/s |   4.9 MiB |  00m00s
[17/22] Installing pylint-0:4.0.5-3.fc4 100% |   4.2 MiB/s |  51.5 KiB |  00m00s
[18/22] Installing python3-dbus-0:1.4.0 100% | 179.0 MiB/s | 549.8 KiB |  00m00s
[19/22] Installing python3-pyxdg-0:0.28 100% | 234.2 MiB/s | 479.6 KiB |  00m00s
[20/22] Installing python3-qubesdb-0:4. 100% |  21.6 MiB/s |  22.1 KiB |  00m00s
[21/22] Installing python3-gobject-base 100% | 314.1 MiB/s |   1.6 MiB |  00m00s
[22/22] Installing python-unversioned-c 100% |  11.8 KiB/s | 424.0   B |  00m00s
$ pylint --extension-pkg-whitelist=qubesdb --errors-only network/qubes-setup-dnat-to-ns qubesagent/test_tools.py
pylint --errors-only: exit 0
$ PYTHONPATH=test-packages:. python3 -m unittest discover -t . -s qubesagent -p "test_*.py" -v
test_conntrack_get_connections (qubesagent.test_firewall.TestFirewallWorker.test_conntrack_get_connections) ... ok
test_handle_addr (qubesagent.test_firewall.TestFirewallWorker.test_handle_addr) ... Failed to parse rules for 10.137.0.3 (No 'policy' defined), blocking traffic
Failed to notify the user about: Failed to parse rules for 10.137.0.3 (No 'policy' defined), blocking traffic ([Errno 2] No such file or directory: 'runuser')
Failed to parse rules for 10.137.0.4 (Rule 'proto=tcp' lack action), blocking traffic
Failed to notify the user about: Failed to parse rules for 10.137.0.4 (Rule 'proto=tcp' lack action), blocking traffic ([Errno 2] No such file or directory: 'runuser')
ok
test_is_blocked (qubesagent.test_firewall.TestFirewallWorker.test_is_blocked) ... ok
test_is_ip6 (qubesagent.test_firewall.TestFirewallWorker.test_is_ip6) ... ok
test_list_targets (qubesagent.test_firewall.TestFirewallWorker.test_list_targets) ... ok
test_main (qubesagent.test_firewall.TestFirewallWorker.test_main) ... Failed to parse rules for 10.137.0.4 (Rule 'proto=tcp' lack action), blocking traffic
Failed to notify the user about: Failed to parse rules for 10.137.0.4 (Rule 'proto=tcp' lack action), blocking traffic ([Errno 2] No such file or directory: 'runuser')
Failed to parse rules for 10.137.0.3 (No 'policy' defined), blocking traffic
Failed to notify the user about: Failed to parse rules for 10.137.0.3 (No 'policy' defined), blocking traffic ([Errno 2] No such file or directory: 'runuser')
ok
test_main_blocks_signals_during_qdb_operations (qubesagent.test_firewall.TestFirewallWorker.test_main_blocks_signals_during_qdb_operations) ... Failed to parse rules for 10.137.0.4 (Rule 'proto=tcp' lack action), blocking traffic
Failed to notify the user about: Failed to parse rules for 10.137.0.4 (Rule 'proto=tcp' lack action), blocking traffic ([Errno 2] No such file or directory: 'runuser')
Failed to parse rules for 10.137.0.3 (No 'policy' defined), blocking traffic
Failed to notify the user about: Failed to parse rules for 10.137.0.3 (No 'policy' defined), blocking traffic ([Errno 2] No such file or directory: 'runuser')
ok
test_read_rules (qubesagent.test_firewall.TestFirewallWorker.test_read_rules) ... ok
test_run_user_script (qubesagent.test_firewall.TestFirewallWorker.test_run_user_script) ... ok
test_000_chain_for_addr (qubesagent.test_firewall.TestNftablesWorker.test_000_chain_for_addr) ... ok
test_001_create_chain (qubesagent.test_firewall.TestNftablesWorker.test_001_create_chain) ... ok
test_002_prepare_rules4 (qubesagent.test_firewall.TestNftablesWorker.test_002_prepare_rules4) ... ok
test_003_prepare_rules6 (qubesagent.test_firewall.TestNftablesWorker.test_003_prepare_rules6) ... ok
test_004_apply_rules4 (qubesagent.test_firewall.TestNftablesWorker.test_004_apply_rules4) ... ok
test_005_apply_rules6 (qubesagent.test_firewall.TestNftablesWorker.test_005_apply_rules6) ... ok
test_006_init (qubesagent.test_firewall.TestNftablesWorker.test_006_init) ... ok
test_007_cleanup (qubesagent.test_firewall.TestNftablesWorker.test_007_cleanup) ... ok
test_008_update_connected_ips (qubesagent.test_firewall.TestNftablesWorker.test_008_update_connected_ips) ... ok
test_009_update_connected_ips_empty (qubesagent.test_firewall.TestNftablesWorker.test_009_update_connected_ips_empty) ... ok
test_010_update_connected_ips_missing (qubesagent.test_firewall.TestNftablesWorker.test_010_update_connected_ips_missing) ... ok
test_701_dns_info (qubesagent.test_firewall.TestNftablesWorker.test_701_dns_info) ... ok
test_702_dns_info_qubesdb_path_length_crash (qubesagent.test_firewall.TestNftablesWorker.test_702_dns_info_qubesdb_path_length_crash) ... Unable to add DNS information for prod-dynamite-prod-05-us-signaler-pa.clients6.google.com (10.137.0.22) due to qubesdb path length limit
See https://github.com/QubesOS/qubes-issues/issues/9084
ok
test_nonexistent_file (qubesagent.test_getimgrgba.TestGetImageRGBA.test_nonexistent_file)
Non-existent file should cause script to exit with non-zero code. ... skipped 'GraphicsMagick (gm) not installed'
test_svg_with_explicit_dimensions (qubesagent.test_getimgrgba.TestGetImageRGBA.test_svg_with_explicit_dimensions)
SVG with explicit width/height should convert successfully. ... skipped 'GraphicsMagick (gm) not installed'
test_svg_without_dimensions (qubesagent.test_getimgrgba.TestGetImageRGBA.test_svg_without_dimensions)
SVG without explicit width/height (only viewBox) should convert successfully. ... skipped 'GraphicsMagick (gm) not installed'
test_00_trivial (qubesagent.test_tools.TestFilecopy.test_00_trivial) ... skipped "['qfile-agent', 'qfile-unpacker'] not built"
test_10_shadowed_by_mount (qubesagent.test_tools.TestFilecopy.test_10_shadowed_by_mount) ... skipped "['qfile-agent', 'qfile-unpacker'] not built"
test_00_foreign_mode_prefers_default_route_vpn_link (qubesagent.test_tools.TestSetupDnatResolved.test_00_foreign_mode_prefers_default_route_vpn_link) ... ok
test_01_stub_mode_multi_link_prefers_default_route (qubesagent.test_tools.TestSetupDnatResolved.test_01_stub_mode_multi_link_prefers_default_route) ... ok
test_02_non_foreign_global_dns_preserved (qubesagent.test_tools.TestSetupDnatResolved.test_02_non_foreign_global_dns_preserved) ... ok
test_03_foreign_mode_without_link_dns_reads_resolv_conf (qubesagent.test_tools.TestSetupDnatResolved.test_03_foreign_mode_without_link_dns_reads_resolv_conf) ... ok
test_00_decode_simple (qubesagent.test_vmexec.TestVmExec.test_00_decode_simple) ... ok
test_01_decode_empty (qubesagent.test_vmexec.TestVmExec.test_01_decode_empty) ... ok
test_02_decode_escaping (qubesagent.test_vmexec.TestVmExec.test_02_decode_escaping) ... ok
test_03_decode_errors (qubesagent.test_vmexec.TestVmExec.test_03_decode_errors) ... ok
test_10_main_exec (qubesagent.test_vmexec.TestVmExec.test_10_main_exec) ... ok
test_11_main_fail (qubesagent.test_vmexec.TestVmExec.test_11_main_fail) ... This service requires exactly one argument
Decode error: illegal characters found
ok
test_00_load_desktop_entry (qubesagent.test_xdg.TestXdg.test_00_load_desktop_entry) ... ok
test_01_init_to_string (qubesagent.test_xdg.TestXdg.test_01_init_to_string) ... ok

----------------------------------------------------------------------
Ran 39 tests in 0.024s

OK (skipped=5)
```

</details>

Fixes QubesOS/qubes-issues#9582

Written with AI assistance.
