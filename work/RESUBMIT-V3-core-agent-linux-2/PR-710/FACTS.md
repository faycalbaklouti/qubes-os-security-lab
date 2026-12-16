# Facts for the body of QubesOS/qubes-core-agent-linux#710

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-2), 16 Dec 2026, from the final diff (commits 5bfa518c
and 2e875228, tree a0eb07b6) and the runs of this lane. Place: V visible, T bold Testing and verification fold, F plain
fold with decisive lines. The proof page link is written PROOF_URL. Kind bug:mid, no security claim (downstream IPv6
forwarding stays blocked by qubes-firewall on the official package too).

## What breaks (V)
- A qube with IPv6 off (the default) loads the IPv6-enabled rules instead of qubes-ipv6-disabled.nft. So it accepts
  Router Advertisements from its upstream and takes a global IPv6 address and a default route from them.
- QubesOS/qubes-issues#11375.

## Cause (V, one sentence)
- Since commit 28b95535 ("Replace iptables with nftables") start() in network/qubes-iptables is called with "ipv4" and
  "ipv6", but the check for IPv6 off still compares against "ip6tables".

## The change (V)
- Compare against "ipv6", so the disabled rules load.
- In qubes-ipv6-disabled.nft: accept established and related input, so IPv6 connections the qube opens itself, for
  example in a VPN tunnel, still get their replies (the enabled rules allowed that until now; the pre-nftables
  disabled rules did not, so a maintainer may prefer strict blocking). Declare the custom-input and custom-forward
  chains of table ip6 qubes, so user rules can still be added; nothing jumps to them while IPv6 is off.
- qubes-ipv6.nft removes the disabled filter table if it was loaded before, so its drop policy doesn't survive
  loading the enabled rules.
- A unit test (separate commit) runs qubes-iptables with stub nft and qubesdb-read and checks which rule files it
  loads with and without the IPv6 QubesDB keys.

## Verification (T: three to five plain sentences)
- Bare-metal Qubes OS 4.3.2. RPMs built from v4.3.48 plus the fix commit, and a control build of v4.3.48 alone, each in
  a throwaway clone of fedora-44-xfce; the official 4.3.48-1.fc44 template as the third arm. The three changed runtime
  files are identical on v4.3.48 and main.
- Chain: client qube -> net qube with IPv6 off -> uplink qube that sends Router Advertisements for 2001:db8:f5::/64.
- Official and control: the net qube had the IPv6-enabled rules (ip6 qubes forward policy accept) and took a global
  address and a default route from the advertisements. With the fix: qbs-filter loaded, only the link-local address,
  no IPv6 default route.
- With the fix, still working: client IPv4 through the net qube, rules added to both custom chains, an IPv6 ping over a
  point-to-point tunnel the net qube opened (3/3), loading qubes-ipv6.nft afterwards removes qbs-filter, and a net
  qube with the ipv6 feature on loads the same rules as on the official package.
- `./run-tests` and CI's shellcheck line pass on each commit; the new test fails on main without the fix (the IPv6-off
  case only).
- Not run: Debian templates.
- Full logs: PROOF_URL

## Decisive lines (F, one fold per run)
Official package, net qube with IPv6 off, after the advertisements:
```
table ip6 qubes {
		type filter hook forward priority filter; policy accept;
    inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra 
default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1793sec hoplimit 64 pref medium
```
With the fix:
```
table ip6 qbs-filter {
		type filter hook input priority filter; policy drop;
		type filter hook forward priority filter; policy drop;
[after]
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
[default route]
(end)
```
With the fix, checks that keep working:
```
client -> net qube IPv4: 2 received
rule in ip6 qubes custom-input: rc=0
rule in ip6 qubes custom-forward: rc=0
IPv6 ping over a point-to-point tunnel opened by the net qube: 3 received
load qubes-ipv6.nft afterwards: rc=0
table ip qubes table ip6 qubes table ip qubes-firewall table ip6 qubes-firewall table inet qubes-nat-accel
```
Unit test, the test commit alone on main:
```
FAIL: test_00_ipv6_disabled (qubesagent.test_qubes_iptables.TestQubesIptables.test_00_ipv6_disabled)
Ran 38 tests in 0.321s
FAILED (failures=1)
```

## References (V, last lines)
- Fixes QubesOS/qubes-issues#11375

## Not for the body
- Model names, lane and host names, KSM state.
