# PLAN: QubesOS/qubes-core-agent-linux#710 (bring to the 15 Dec standard)

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. The posted code (a70960a7) was written by Gemini 4 Carbon
(RESUBMIT-ATTRIB), so every changed line is written again here.

## Problem

Qubes with IPv6 off (the default) load the IPv6-enabled ruleset instead of `qubes-ipv6-disabled.nft`. Since
28b95535 ("Replace iptables with nftables") `start()` in network/qubes-iptables is called with `ipv4` and `ipv6`, but
the IPv6-off check still compares against `ip6tables`, so it never matches (QubesOS/qubes-issues#11375). Seen live:
a net qube with IPv6 off takes a global address and a default route from Router Advertisements of its upstream.

## Code: options

A. The posted behaviour: the one-word fix, plus (1) `ct state established,related accept` in the disabled ruleset's
   input, (2) empty `custom-input`/`custom-forward` chains in `table ip6 qubes` of the disabled file, (3)
   `delete table ip6 qbs-filter` at the top of qubes-ipv6.nft. Test file of 114 lines.
B. The fix plus (1) and (2), without (3).
C. The fix plus (2) only.

Evidence for the choice:
- The disabled path was designed to block everything: 715693b9 (marmarek, "network: IPv6-enabled firewall") adds
  the enabled ruleset "instead of blocking everything", and the pre-nftables `ip6tables` file it falls back to has
  `INPUT DROP` with only `-i lo -j ACCEPT`, no RELATED,ESTABLISHED. (1) is a new behaviour, not a restoration.
- (3) has no caller: qubes-iptables is a oneshot `RemainAfterExit` unit run once at boot, nothing reloads it when
  IPv6 appears, and its only action is `start`.
- (2) keeps something working that the fix would otherwise break: `table ip6 qubes` already exists in such a qube
  (qubes-antispoof.nft creates it), but without the two reserved chains, so a user firewall script that adds a
  rule to `ip6 qubes custom-input` or `custom-forward` (the chains qubes-ipv6.nft reserves "for end-users") would
  fail with the fix. Rules there are never reached, which is right when all IPv6 is dropped.

Preferred: C. One word in qubes-iptables and four lines in qubes-ipv6-disabled.nft. Limit to state: a qube with
IPv6 off now drops all inbound IPv6 again, including replies inside a VPN tunnel that the qube itself runs (as
before 28b95535).

Test: one unittest module in qubesagent/ (the repository's fixture), run by ./run-tests: run network/qubes-iptables
`start` with stub `nft` and `qubesdb-read` on PATH and check which files it loads with IPv6 off and on. It goes in
its own commit after the fix, since the IPv6-off case fails on the base; the RPM %files entry goes with it. Kept
small (about 40 lines), so the 3:1 test ratio stays near the fix.

End to end: rebuild the RPMs from v4.3.48 plus the fix commit and repeat the published run (net qube with IPv6
off, Router Advertisements from its upstream: stock vs patched), plus two regression checks: a net qube with IPv6
on loads the same rules as stock, and `nft add rule ip6 qubes custom-input ...` works with IPv6 off.

## Text: options

1. Short body for the package maintainer: what breaks (a qube with IPv6 off accepts IPv6 from upstream), the cause
   in one sentence, the change, the one limit (replies inside an in-qube IPv6 tunnel are dropped, as designed); the
   bold Testing and verification fold; one plain fold with the decisive before/after lines; `Fixes
   QubesOS/qubes-issues#11375`; the AI disclosure sentence.
2. The commit body as the description: lacks the verification fold.

Preferred: 1, from FACTS.md. Title unchanged: `network: load qubes-ipv6-disabled.nft when IPv6 is off [bug:mid]`.

## Decision (after the plan round)

To be filled from round 1.
