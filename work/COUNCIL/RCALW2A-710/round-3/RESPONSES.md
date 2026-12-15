# RCALW2A-710 round 3 (reply): responses

Author: Claude Opus 5.5. Valid critics: GPT 6.3 Astra (1 blocking), Gemini 4 Neon (2 blocking); Gemini 4 Carbon timed
out (not counted, and not named in the disclosure).

## Blocking

1. (Neon) "a qube whose `ipv6` feature is unset loads qubes-ipv6-disabled.nft" is inexact: qubes-iptables picks the
   rules from the QubesDB keys /qubes-ip6 and /qubes-netvm-gateway6, so a qube below an IPv6-enabled net qube loads
   the full rules. Fixed: the comment now speaks of sys-net with the feature unset, as it is by default; sys-net has
   no net qube above it, so both keys are absent there and the PR would load the disabled rules.
2. (Neon, GPT) "drops incoming ICMPv6 and DHCPv6" overstates, because the posted rules accept established and related
   traffic. Fixed with GPT's narrower claim: the proposed rules would drop unsolicited router advertisements on the
   external interface of sys-net. That holds for the posted file and for the one-word fix.

## Non-blocking

- Pronoun after "I'm closing this", heavy subject, chained clauses: fixed by the rewrite (W7, S2, S6).
- Backticks: `ipv6`, `ip6tables`, `qubes-iptables` and `main` are code; sys-net stays a qube name in plain text.
- The last sentence: now "The comparison with `ip6tables` in `qubes-iptables` still never matches on `main`." It
  states the remaining defect without a design question.
- One reference: only marmarek's comment is linked; the docs link is dropped (it repeats the reason).
- Disclosure: reviewers named from the valid critiques of all rounds (GPT 6.3 Astra, Gemini 4 Neon); Gemini 4 Carbon
  timed out in every round and is not named.
- The #11375 correction stays a separate handoff (PR-710/ISSUE-11375-HANDOFF.md), flagged for the orchestrator.
