# RCALW2A-710 round 1 (plan): responses

Author: Claude Opus 5.5. Valid critic: GPT 6.3 Astra; Gemini 4 Neon and Gemini 4 Carbon timed out (round
incomplete). Outcome codes as in the skill.

## Blocking

1. Option 2 may break IPv6 on interfaces outside Qubes networking. Accepted, and it changes the decision. The
   networking page says, since qubes-doc c6b0237d (unman, 2025-04-19): "Setting or unsetting the `ipv6` feature
   only affects qubes-configured networking. It does not affect e.g. external interfaces. If you want to restrict
   IPv6 on these interfaces change the settings in Network Manager." That describes what the code does today, with
   the dead comparison: every qube loads qubes-ipv6.nft, whose input chain accepts ICMPv6, DHCPv6 replies and
   established traffic from non-downstream interfaces, so sys-net's own network card keeps IPv6. qubes-ipv6-disabled.nft
   drops all IPv6 input except loopback (chain input, policy drop, only `iif lo accept`). Loading it, as the posted
   PR and options 2 and 3 do, removes IPv6 from sys-net's own network card in the default configuration (ipv6 off),
   which the page says the feature doesn't do. Option 3's established,related rule doesn't help: router
   advertisements and DHCPv6 are still dropped, so there is no address to connect from. No revision of this PR
   matches the documented behaviour without a new design (drop IPv6 only on Qubes interfaces, groups 1 and 2, when
   the feature is off), which is the maintainers' call and not a fix for a reported user problem.
2. No regression test catches the bug. Moot for this PR; tracker note: no qubes-core-admin integration test checks
   which IPv6 rule set a qube without the feature loads.
3. Fedora only, no reproduction on main. Moot: no code ships. The rule files and qubes-iptables are identical on
   main and v4.3.48 (git diff v4.3.48 origin/main: no change).

## Non-blocking

- Keep the selector change, drop the extras, keep the subject: moot (no revision).
- T1/W4/T7 wording points: applied to the comment text, which states only what the page and the rule file say.

## Decision

Option 4, new: no code revision. Withdraw the PR with a short correction on it: loading the IPv6-off rules would
also drop IPv6 on sys-net's own network card, which the networking page says the ipv6 feature doesn't affect, so
the PR would change documented behaviour; the dead "ip6tables" comparison and whether IPv6-off should cover only
Qubes interfaces are left to the maintainers. The same correction belongs on QubesOS/qubes-issues#11375 (our
issue; its Expected behaviour asks for the disabled rules), recorded for the orchestrator. Plan of the comment in
PR-710/PLAN.md (revised); the text goes through its own round.
