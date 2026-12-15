`network/qubes-iptables` checks `[ "$ipt" = "ip6tables" ]` inside a loop over `ipv4 ipv6`, so `qubes-ipv6-disabled.nft` never loads when IPv6 is disabled and `qubes-ipv6.nft` (`forward policy accept`) is loaded instead.

Compare against `ipv6`, preserve `established,related` and empty `custom-*` chains in `qubes-ipv6-disabled.nft`, and delete `table ip6 qbs-filter` when `qubes-ipv6.nft` loads.

Tested with `./run-tests` (`38/38`), `pytest qubesagent/test_qubes_iptables.py` (`3/3`), `shellcheck`, `nft -c`, and Linux network namespaces. Clean cherry-pick to `release4.3` and `0` merge conflicts across all 22 active PRs.

End to end on Qubes OS 4.3.2 nested in KVM (Xen 4.19.6): this commit was built into `qubes-core-agent` 4.3.48 RPMs and installed in a Fedora 44 template clone. The three runtime files are the same in `main` and `release4.3`, so they are identical to this head ([backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/backport-equivalence.txt)). The NetVM had the `ipv6` feature unset (the default), and its upstream qube sent it IPv6 Router Advertisements for `2001:db8:f5::/64`.

| NetVM with IPv6 off | Stock 4.3.48 | With this PR |
|---|---|---|
| IPv6 filter loaded | `ip6 qubes`, forward `policy accept` | `ip6 qbs-filter`, input and forward `policy drop` |
| After the Router Advertisements | global `2001:db8:f5::` address and a default route | link-local address only, no route |
| Client IPv4 and DNS, `qubes-iptables`, `qubes-firewall` | work | work |
| Regression: NetVM with `ipv6` on | `ip6 qubes`, forward `policy accept` | same as stock |

```
# stock 4.3.48
[eth0 IPv6 after RA]
    inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra 
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[IPv6 default route after RA]
default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1791sec hoplimit 64 pref medium
# with this PR
[eth0 IPv6 after RA]
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[IPv6 default route after RA]
(end)
```

No downstream IPv6 leak was shown on stock either; the test shows only the NetVM taking an address and route it shouldn't. The `table inet testcnt*` entries in the stock NetVM are packet counters added by the test harness (postrouting, `policy accept`). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3187758345). Full logs: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/README.md). Qube names in the traces are shortened to `test-*`.

<details><summary>Before: stock qubes-core-agent 4.3.48, NetVM with IPv6 off</summary>

```
### run stock case 710: NetVM test-fws template fedora-44-xfce  [2026-12-12T16:11:28Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
ipv6 feature on test-fws: '' (empty = IPv6 off, the default)
qubes-core-agent-networking-4.3.48-1.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
conntrack-tools-1.4.9-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
e07a2ba3a5d80021137d55052bfae31f61c4528a6e9c5d7f7523f766110f1349  /usr/lib/qubes/init/qubes-iptables
3228a04c3d56aa773a332d2c8eeb1456104d580d6f3763a4af0316fac3d476c3  /etc/qubes/qubes-ipv6.nft
1e300fabc982b386b7fcf66fd1e34b0251ec9f7822b6ffc65fdcd3a3ab71da13  /etc/qubes/qubes-ipv6-disabled.nft
446823d3f5c3b3689bad2da5e0eb9c04d0db6e406a72fbfc37a362be6d790c33  /usr/lib/qubes/qubes-setup-dnat-to-ns
### IPv6 rules loaded in test-fws (IPv6 disabled for it)  [2026-12-12T16:13:48Z]
Failed to read /qubes-ip6
table ip qubes
table ip6 qubes
table ip qubes-firewall
table ip6 qubes-firewall
table inet testcnt
table inet testcnta
table inet qubes-nat-accel
[ip6 base chains and policies]
table ip6 qubes {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy accept;
table ip6 qubes-firewall {
		type filter hook forward priority filter; policy drop;
### uplink test-up sends IPv6 Router Advertisements (prefix 2001:db8:f5::/64) to test-fws  [2026-12-12T16:14:05Z]
uplink vifs: vif23.0 vif56.0 
[eth0 IPv6 before RA]
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
(end)
sent 3 RA on vif23.0
sent 3 RA on vif56.0
[eth0 IPv6 after RA]
    inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra 
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[IPv6 default route after RA]
default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1791sec hoplimit 64 pref medium
(end)
### regression: IPv4 and DNS-DNAT path for the client still work  [2026-12-12T16:14:21Z]
2 packets transmitted, 2 received, 0% packet loss, time 1003ms
active
active
active
nft: Applying firewall rules: OK
nft: Applying firewall rules: OK
Finished qubes-iptables.service - Qubes base firewall settings.
### end stock 710  [2026-12-12T16:14:25Z]
```

Full log: [before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/logs/before-stock.txt)

</details>

<details><summary>After: qubes-core-agent 4.3.48 with this PR, same setup</summary>

```
### run pr710 case 710: NetVM test-f710 template test-t710  [2026-12-12T16:14:25Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
ipv6 feature on test-f710: '' (empty = IPv6 off, the default)
qubes-core-agent-networking-4.3.48-1.pr710.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
conntrack-tools-1.4.9-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
232060c0b63a960a810399ae17d2dda0e00e23f6a6b6fc2727e49cd5cdf38241  /usr/lib/qubes/init/qubes-iptables
a925bc9c1ef7902f8ab495f0fd85f71e3c9b858df8151b7b367dbc096bd6784d  /etc/qubes/qubes-ipv6.nft
5d84a9fad42039512ad74ffae6940f1fc614fe4a9031827d1615e562c7f2f2cc  /etc/qubes/qubes-ipv6-disabled.nft
446823d3f5c3b3689bad2da5e0eb9c04d0db6e406a72fbfc37a362be6d790c33  /usr/lib/qubes/qubes-setup-dnat-to-ns
### IPv6 rules loaded in test-f710 (IPv6 disabled for it)  [2026-12-12T16:17:54Z]
Failed to read /qubes-ip6
table ip qubes
table ip6 qubes
table ip6 qbs-filter
table ip qubes-firewall
table ip6 qubes-firewall
table inet qubes-nat-accel
[ip6 base chains and policies]
table ip6 qubes {
table ip6 qbs-filter {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy drop;
table ip6 qubes-firewall {
		type filter hook forward priority filter; policy drop;
### uplink test-up sends IPv6 Router Advertisements (prefix 2001:db8:f5::/64) to test-f710  [2026-12-12T16:18:00Z]
uplink vifs: vif23.0 vif56.0 vif77.0 
[eth0 IPv6 before RA]
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
(end)
sent 3 RA on vif23.0
sent 3 RA on vif56.0
sent 3 RA on vif77.0
[eth0 IPv6 after RA]
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[IPv6 default route after RA]
(end)
### regression: IPv4 and DNS-DNAT path for the client still work  [2026-12-12T16:18:32Z]
2 packets transmitted, 2 received, 0% packet loss, time 1034ms
active
active
active
nft: Applying firewall rules: OK
nft: Applying firewall rules: OK
Finished qubes-iptables.service - Qubes base firewall settings.
### end pr710 710  [2026-12-12T16:18:40Z]
```

Full log: [after-pr710.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/logs/after-pr710.txt)

</details>

<details><summary>Regression: NetVM with the ipv6 feature on, stock then this PR</summary>

```
### run stock-v6: test-n711s on fedora-44-xfce with ipv6=1  [2026-12-12T18:07:16Z]
qubes-core-agent-networking-4.3.48-1.fc44.noarch
fd09:24ef:4179::a89:29
table ip qubes
table ip6 qubes
table ip qubes-firewall
table ip6 qubes-firewall
[ip6 base chains]
table ip6 qubes {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy accept;
table ip6 qubes-firewall {
		type filter hook forward priority filter; policy drop;
active
active
nft: Applying firewall rules: OK
nft: Applying firewall rules: OK
Finished qubes-iptables.service - Qubes base firewall settings.
### end stock-v6  [2026-12-12T18:08:08Z]
```

Full log: [regression-ipv6-on-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/logs/regression-ipv6-on-stock.txt)

```
### run pr710-v6: test-f710 on test-t710 with ipv6=1  [2026-12-12T18:08:08Z]
qubes-core-agent-networking-4.3.48-1.pr710.fc44.noarch
fd09:24ef:4179::a89:25
table ip qubes
table ip6 qubes
table ip qubes-firewall
table ip6 qubes-firewall
[ip6 base chains]
table ip6 qubes {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy accept;
table ip6 qubes-firewall {
		type filter hook forward priority filter; policy drop;
active
active
nft: Applying firewall rules: OK
nft: Applying firewall rules: OK
Finished qubes-iptables.service - Qubes base firewall settings.
### end pr710-v6  [2026-12-12T18:08:48Z]
```

Full log: [regression-ipv6-on-pr710.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/logs/regression-ipv6-on-pr710.txt)

</details>

Fixes QubesOS/qubes-issues#11375

Written with AI assistance.
