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

Step 2 shows only these tables:
```
table ip6 qubes {
table ip6 qubes-firewall {
```

### Additional information

`qubes-iptables` checks for `ip6tables` to load the disabled rule set but receives `ipv6`, so the check never matches: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-iptables#L38-L59. QubesOS/qubes-core-agent-linux#710 fixes the check.

In a live test on stock R4.3.2, a net qube with IPv6 off acquired a global IPv6 address and a default route from its upstream qube's router advertisements. With the fix, it kept only its link-local address and had no IPv6 route. The test showed no downstream IPv6 leak because `ip6 qubes-firewall` still drops forwarded IPv6. I did not test enabling IPv6 on a running qube.

[collapsed: Stock run and the #710 live test (decisive lines)]

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
