### Qubes OS release

R4.3 (`qubes-core-agent-networking` 4.3.48)

### Brief summary

Qubes with IPv6 off load the firewall rules meant for IPv6 on. IPv6 is off by default, so the rules for IPv6 off are never used. Those rules drop all IPv6 input except on loopback, and all forwarded IPv6.

### Steps to reproduce

In dom0:

1. Check that IPv6 is off for `sys-firewall` and its net qube. No output and exit status 1 mean that the feature isn't set, which is the default.

   ```sh
   qvm-features sys-firewall ipv6
   qvm-features sys-net ipv6
   ```

2. List the IPv6 tables and base chains in `sys-firewall`:

   ```sh
   qvm-run -u root -p sys-firewall 'nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'
   ```

### Expected behavior

Step 2 shows the `qbs-filter` table from [`qubes-ipv6-disabled.nft`](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-ipv6-disabled.nft), whose input and forward chains drop by default.

### Actual behavior

Step 2 shows no `qbs-filter` table, and the forward chain of the `qubes` table accepts by default:

```
table ip6 qubes {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy accept;
table ip6 qubes-firewall {
		type filter hook forward priority filter; policy drop;
```

### Additional information

The cause is in the `qubes-iptables` script. The script [calls its start function](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-iptables#L58-L60) with `ipv6`, but that function [checks for `ip6tables`](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-iptables#L37-L40) when it picks the rules for IPv6 off. The two names have differed since QubesOS/qubes-core-agent-linux@28b95535 ("Replace iptables with nftables", 2023). QubesOS/qubes-core-agent-linux#710 fixes the check.

In the live test of that fix, the test qube provided network and had IPv6 off. It took a global IPv6 address and a default route from router advertisements sent by its net qube. With the fix, it kept only its link-local address ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/README.md)). I didn't test IPv6 traffic from downstream qubes. In `sys-firewall`, the forward chain of the `qubes-firewall` table drops by default, as the output above shows.

<details><summary>Log of my run of the steps</summary>

```
# 2026-12-15T10:26:14Z QubesOS/qubes-issues#11375: steps run as written, as the dom0 user
# Qubes release 4.3.2 (R4.3); qubes-core-dom0-4.3.53-1.fc41.noarch ; xen 4.19.6
# test system setup, not part of the steps: timeout 120 qvm-run -p sys-firewall true || { qvm-shutdown --wait --timeout 180 sys-firewall; qvm-start sys-firewall; }
# 1. Check that IPv6 is off for sys-firewall and its net qube (no output and exit status 1 mean the feature is not set, which is the default)
$ qvm-features sys-firewall ipv6
[exit status 1]
$ qvm-features sys-net ipv6
[exit status 1]
# 2. List the IPv6 tables and base chains in sys-firewall
$ qvm-run -u root -p sys-firewall 'nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'
table ip6 qubes {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy accept;
table ip6 qubes-firewall {
		type filter hook forward priority filter; policy drop;
# check, not part of the steps: $ qvm-run -u root -p sys-firewall 'rpm -q qubes-core-agent-networking; qubesdb-read /qubes-ip6; ls /etc/qubes/qubes-ipv6*.nft'
qubes-core-agent-networking-4.3.48-1.fc44.noarch
Failed to read /qubes-ip6
/etc/qubes/qubes-ipv6-disabled.nft
/etc/qubes/qubes-ipv6.nft
# check, not part of the steps: $ qvm-prefs sys-firewall template; qvm-prefs sys-firewall provides_network; qvm-service sys-firewall qubes-firewall
default-dvm
True
[exit status 1]
# 2026-12-15T10:26:17Z end
```

The run and the script that ran it are in [this folder](PROOF_URL).

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by Gemini 4 Neon, Claude Fable 5.2 and unknown, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
