### Qubes OS release

R4.3 (`qubes-core-agent-networking` 4.3.48), also on `main`

### Brief summary

With IPv6 off (the default), qubes load the IPv6-on rules, whose forward chain accepts by default. They never load the IPv6-off table `ip6 qbs-filter`, whose input and forward chains drop by default. This includes the default `sys-firewall`.

### Steps to reproduce

On stock Qubes OS 4.3.2 with `sys-firewall` as installed, run in dom0:

1. Check that IPv6 is off for `sys-firewall` and its net qube. No output and exit status 1 mean the feature is unset.
   `qvm-features sys-firewall ipv6`
   `qvm-features sys-net ipv6`
2. List the IPv6 tables and base chains in `sys-firewall`:
   `qvm-run -u root -p sys-firewall 'nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'`

### Expected behavior

Step 2 shows `ip6 qbs-filter` with `policy drop` on input and forward.

### Actual behavior

Step 2 shows only these tables, with no `qbs-filter`:
```
table ip6 qubes {
table ip6 qubes-firewall {
```

### Additional information

`qubes-iptables` checks for `ip6tables` to load the disabled rule set but receives `ipv6`, so the check never matches: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-iptables#L38-L59. QubesOS/qubes-core-agent-linux#710 fixes the check.

In a live test on stock R4.3.2, a net qube with IPv6 off acquired a global IPv6 address and a default route from its upstream qube's router advertisements. With the fix, it kept only its link-local address and had no IPv6 route. The test showed no downstream IPv6 leak because `ip6 qubes-firewall` still drops forwarded IPv6. I did not test enabling IPv6 on a running qube.

<details><summary>Stock run and the #710 live test (decisive lines)</summary>

Stock R4.3.2:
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

Stock net qube after the router advertisements:
```
    inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra
default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1791sec hoplimit 64 pref medium
```

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-issues__11375-steps/README.md (steps) and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-agent-linux__710/README.md (live test of #710).

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
