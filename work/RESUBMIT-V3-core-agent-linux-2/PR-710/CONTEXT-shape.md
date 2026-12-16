# Context: QubesOS/qubes-core-agent-linux#710, shape round on the final tree

Final series on main 573c5c05: 5bfa518c (fix, tree 21d72776) then 2e875228 (test module and its %files line, tree
a0eb07b6e88ffcc57c2c65f4ddf2a9837129908c), replacing the posted a70960a7 (Gemini 4 Carbon). Written by Claude Opus 5.5 in
this lane. Diff vs main: posted 5 files +129 -1; this 5 files +63 -1. Behaviour as posted (round 1 chose A): one word in
network/qubes-iptables, established/related and the two reserved chains in qubes-ipv6-disabled.nft, the idempotent
cleanup in qubes-ipv6.nft. Round 2 fixed the test's quoting (cwd and relative paths) and the messages.

Three arms of the unit test: the test alone on main fails test_00 only; the fix alone passes 35; the series passes 38.
Live, bare-metal Qubes OS 4.3.2, RPMs from v4.3.48 plus the fix (runtime blobs equal to main's), official 4.3.48 and a
control rebuild as the other arms; chain client -> net qube (IPv6 off) -> uplink qube sending Router Advertisements:
- official and control: ip6 qubes forward policy accept, no qbs-filter; after the RA the net qube has a global
  2001:db8:f5:: address and a default route via the uplink.
- patched: qbs-filter loaded (input and forward policy drop); after the RA only the link-local address, no route.
- all arms: client IPv4 through the net qube 2/2; rules added to ip6 qubes custom-input and custom-forward (rc 0); IPv6
  ping over a sit tunnel opened by the net qube 3/3; loading qubes-ipv6.nft afterwards removes qbs-filter (patched).
- IPv6 on (ipv6 feature on the net qube and its uplink): /qubes-ip6 set, no qbs-filter, the enabled rules, as official.
Not run: Debian templates.
