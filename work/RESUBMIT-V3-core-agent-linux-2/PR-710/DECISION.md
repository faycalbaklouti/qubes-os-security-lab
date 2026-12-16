# QubesOS/qubes-core-agent-linux#710: decision

**Rewrite.** The posted commit a70960a7 (5 files, +129 -1, test in the fix commit) was written by Gemini 4 Carbon
(RESUBMIT-ATTRIB). Every changed line is written again in this lane by Claude Opus 5.5, as two commits: 5bfa518c (the
fix) and 2e875228 (the test and its RPM %files line); final tree a0eb07b6e88ffcc57c2c65f4ddf2a9837129908c, 5 files, +63
-1.

Decided by Claude Opus 5.5 (this lane), 16 Dec 2026.

## Owner and the change

`start()` in network/qubes-iptables selects the ruleset; the check for IPv6 off compared against "ip6tables" after
28b95535 passed "ipv6". One word fixes it. The plan round chose the posted behaviour (option A) over a stricter one:
QubesOS/qubes-issues#11375 states that replies to connections the qube opens itself keep working, so the disabled
rules accept established and related input (the pre-nftables rules didn't; the body says so). They also declare the
two chains reserved for users, because `table ip6 qubes` already exists from qubes-antispoof.nft and user rules added to
those chains would otherwise fail. qubes-ipv6.nft removes `qbs-filter` idempotently so its drop policy can't survive a
later load of the enabled rules.

## Tests

Test module in qubesagent/ with the %files line, in its own commit after the fix (it fails on main). Three arms: the
test alone on main fails test_00 only; the fix alone passes 35; the series 38. Live on bare-metal Qubes OS 4.3.2
(official, control rebuild, patched): with the fix the net qube with IPv6 off loads qbs-filter and takes no address or
route from Router Advertisements; client IPv4, both custom chains, an IPv6 reply over a tunnel, the transition to the
enabled rules and a net qube with IPv6 on keep working. Not run: Debian.

## Council

RESUBMIT-V3-core-agent-linux-2-PR-710: round 1 plan (GPT 6.3 Astra, chose A), round 2 patch (test quoting, messages),
round 3 shape on tree a0eb07b6 (GPT 6.3 Astra: ship, clean). Body: RESUBMIT-V3-core-agent-linux-2-PR-710-body.

## Size

`git diff --shortstat` against main: posted 5 files changed, 129 insertions(+), 1 deletion(-); final 5 files changed,
63 insertions(+), 1 deletion(-).

Title unchanged: `network: load qubes-ipv6-disabled.nft when IPv6 is off [bug:mid]`.
