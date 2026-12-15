# RCALW2A-710 round 2 (plan): responses

Author: Claude Opus 5.5. Valid critics: GPT 6.3 Astra (no blocking point, "ready after the non-blocking changes"),
Gemini 4 Neon (3 blocking points); Gemini 4 Carbon timed out (not counted).

## Gemini 4 Neon, blocking

1. The comment misstates what the PR's version of qubes-ipv6-disabled.nft drops. Fixed: the posted PR adds
   `ct state established,related accept`, so the comment no longer says "all IPv6 input except loopback". It names
   what breaks in both versions: incoming ICMPv6 (router advertisements, neighbour discovery) and DHCPv6 replies are
   dropped, so sys-net gets no IPv6 address on its external interface.
2. "Today's code matches the documentation" overstates; marmarek's comment on #9903 is the primary source. Fixed:
   the comment quotes marmarek (QubesOS/qubes-issues#9903, comment 2815309676: the `ipv6` feature is "_only_ about
   qubes-configured networking"; NetworkManager configuration "is not (and probably should not be) influenced by the
   `ipv6` feature") and the networking page, and says only that the comparison never matches. It makes no claim that
   the current behaviour on Qubes interfaces is right.
3. QubesOS/qubes-issues#11375 stays contradicted. Out of scope for this item, recorded as its own item: the
   correction of our issue is a separate public text (an in-place edit; the issue has no comments, so no quoted text
   is rewritten). This lane hands it to the orchestrator with a draft and the facts (PR-710/ISSUE-11375-HANDOFF.md):
   Expected behavior per #9903, the observed result kept, the "fixing only the string isn't enough" paragraph and the
   folds that report the PR's fix removed. It is not folded into this PR's comment, so the comment stays one point.

## Gemini 4 Neon, non-blocking

- Superseded option 2 text at the top of PLAN.md: fixed; marked superseded, the active decision is the last section.
- Name the dead file and the neutral choice (remove the dead path, or restrict the rules to Qubes interfaces): the
  comment names the comparison only, as GPT suggests below; the choice between the two is the maintainers' and the
  comment does not frame it.
- Terms: the comment uses the file name and "the `ipv6` feature"; no possessive on a qube name ("the external
  interface of sys-net"); American spelling.
- No word target: removed; style-check run on the text (0 failures, 0 warnings).
- Checklist: style-check --kind comment, the D6 internal-vocabulary check and the model trailer from the council
  records are in the round-3 notes.

## GPT 6.3 Astra, non-blocking

- "would take IPv6 away from sys-net's own network card": fixed to what the rules drop (router advertisements) on the
  external interface, without claiming a test of an external interface.
- "Today's code matches that": fixed (Neon 2).
- Drop the design question: done; the comment ends with "The "ip6tables" comparison in qubes-iptables still never
  matches."
- "Preferred by the maintainers": marked superseded with the rest of option 2.
- No numeric target; one link; first-person decision; disclosure with the real models: done.
- Issue handoff explicit: done (Neon 3).

## Decision

Comment option 1 with the corrected wording; issue correction as a separate handoff item.
