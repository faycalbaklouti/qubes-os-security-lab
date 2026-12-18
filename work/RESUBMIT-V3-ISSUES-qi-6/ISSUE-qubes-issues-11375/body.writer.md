Title: With IPv6 disabled, qubes load the firewall rules meant for IPv6 enabled [bug:mid]

### Qubes OS release

R4.3 (`qubes-core-agent-networking` 4.3.48)

### Brief summary

When IPv6 is off, which is the default, qubes still load the IPv6 firewall rules meant for IPv6 on. Those rules are the table `ip6 qubes`, and its forward chain accepts by default. The IPv6-disabled rule set is never loaded. That is the table `ip6 qbs-filter`, whose input and forward chains drop by default. This affects every qube with IPv6 off, because `qubes-iptables.service` runs in every qube.

`qubes-iptables` loads the disabled rule set only when the protocol name is `ip6tables`. It is called with `ipv6`, so that check never matches: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-iptables#L38-L59. The names changed when the script moved from iptables to nftables. The code is the same on `main`. QubesOS/qubes-core-agent-linux#710 fixes it.

### Steps to reproduce

On stock Qubes OS 4.3.2 with `sys-firewall` as installed, run in dom0:

1. Check that IPv6 is off for `sys-firewall` and its net qube. No output and exit status 1 mean the feature is not set, which is the default.
   `qvm-features sys-firewall ipv6`
   `qvm-features sys-net ipv6`
2. List the IPv6 tables and base chains in `sys-firewall`:
   `qvm-run -u root -p sys-firewall 'nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'`

### Expected behavior

Step 2 shows a table `ip6 qbs-filter` whose input and forward chains have `policy drop`.

### Actual behavior

Step 2 shows only `ip6 qubes` and `ip6 qubes-firewall`, and there is no `qbs-filter`:
```
table ip6 qubes {
table ip6 qubes-firewall {
```

### Additional information

I also tested the fix live on R4.3.2. On stock, a net qube with IPv6 off picked up a global IPv6 address and a default route from router advertisements sent by its upstream qube. With the fix, it kept only its link-local address and had no IPv6 route. The test did not show an IPv6 leak from downstream qubes, because `ip6 qubes-firewall` still drops forwarded IPv6. I did not test enabling IPv6 on a running qube.

<details><summary>Decisive lines</summary>

The stock steps, as run:
```
$ qvm-features sys-firewall ipv6
[exit status 1]
$ qvm-features sys-net ipv6
[exit status 1]
$ qvm-run -u root -p sys-firewall 'nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'
table ip6 qubes {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy accept;
table ip6 qubes-firewall {
		type filter hook forward priority filter; policy drop;
```

The stock net qube in the #710 live test, after the router advertisements:
```
    inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra
default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1791sec hoplimit 64 pref medium
```

Full logs: PROOF_URL (steps) and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-agent-linux__710/README.md (live test of #710).

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
