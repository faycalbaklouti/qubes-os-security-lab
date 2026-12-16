A qube with IPv6 off (the default) loads the IPv6-enabled rules instead of qubes-ipv6-disabled.nft. As a result, it accepts Router Advertisements from its upstream and takes a global IPv6 address and a default route from them. Since the switch to nftables, `start()` in network/qubes-iptables is called with "ipv6". The check for IPv6 off still compares against "ip6tables".

This PR compares against "ipv6", so the disabled rules load again. The enabled rules allowed two things until now, and the disabled rules now keep them working:
- They accept established and related input. IPv6 connections the qube opens itself, for example in a VPN tunnel, still get their replies.
- They declare the custom-input and custom-forward chains of table ip6 qubes, so users can still add rules there. Nothing jumps to these chains while IPv6 is off.

qubes-ipv6.nft now removes the qbs-filter table if it was loaded before. Without that, its drop policy would stay after the enabled rules load. A separate commit adds a unit test that checks which rule files qubes-iptables loads with and without the IPv6 QubesDB keys.

The pre-nftables disabled rules did not accept established input. If you prefer strict blocking, I'll drop that line.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with three qubes in a chain: a client qube, then a net qube with IPv6 off, then an uplink qube that sends Router Advertisements. With the official 4.3.48 package, and with my own build of v4.3.48 without the fix, the net qube had the IPv6-enabled rules and took a global address and a default route from the advertisements. With the fix, it loaded qbs-filter and kept only its link-local address. Client IPv4, rules in both custom chains, an IPv6 ping over a tunnel the net qube opened, and a net qube with the ipv6 feature on all still worked. `./run-tests` passes on each commit, the new test fails on main without the fix, I did not test Debian templates, and the full logs are at PROOF_URL.

</details>

<details><summary>Net qube with IPv6 off, official package, after the advertisements</summary>

```
table ip6 qubes {
		type filter hook forward priority filter; policy accept;
    inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra 
default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1793sec hoplimit 64 pref medium
```

</details>

<details><summary>Net qube with IPv6 off, with the fix</summary>

```
table ip6 qbs-filter {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy drop;
[after]
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[default route]
(end)
```

</details>

Fixes QubesOS/qubes-issues#11375

Written with AI assistance: AI models found the bug in an automated audit, wrote the fix, the test and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
