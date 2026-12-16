# DECISION: Whonix/anon-gw-anonymizer-config#11 - withdraw (no revision queued)

Decided by Claude Opus 5.5 (this lane; the writer gate ran it on Opus because Fable 5.2 access is constrained) on 16 Dec 2026 after reading the PR head `149e7a22` (still the head, `git ls-remote refs/pull/11/head`), its one commit, the body, the snapshot (taken 2026-12-16 05:11 UTC: no comments, no reviews, no labels), issue #10, the L5b proof folder (`proofs/Whonix__anon-gw-anonymizer-config__11`), the queued items for #10 and onion-grater#16, upstream `master` `d498a4a6` (still upstream's head) and onion-grater `master` `347c8f0`. Plan round (council round 1, GPT 6.3 Astra) agreed with the choice and corrected three statements; this file has the corrected wording.

## What the PR does

It adds `apparmor-profiles: ['*']` to the single filter in `etc/onion-grater-merger.d/30_whonix-default.yml` (+3/-1, one commit, no tests; the repository has none). Its title says "Harden".

## What the change does in onion-grater

`FilteredControlPortProxyHandler.handle()` (onion-grater `usr/lib/onion-grater` line 904) picks matchers by client address: a loopback client is matched on `apparmor-profiles` and `users`, any other client on `hosts` only. `match_and_parse_filter()` in the same class treats a missing key as an empty list, so a filter without `apparmor-profiles` never matches a loopback client. The merger copies `exe-paths` into the generated file as it copies any key (its `fixed_value_elements` names `match-exe-paths`, not `exe-paths`), but onion-grater does not use `exe-paths` to match clients.

Scratch check with onion-grater's verbatim match expression on both files (`tmp/scratch/check.py`), which shows a profile match, not command execution:

```text
base.yml loopback client matches default profile: False | remote client matches: True
head.yml loopback client matches default profile: True | remote client matches: True
```

So the patch does not tighten filtering. The wildcard broadens the loopback match. Neither build accepted a loopback command in the live test (L5b, both builds: `BrokenPipeError`).

## Who is affected

No one in the configurations we looked at. The default non-Qubes configuration starts onion-grater with `--listen-interface eth1` (`whonix-gw-network-conf` `30_cpfpy.conf`), and the tested Qubes-Whonix 18 installation listened on the gateway interface (`listening on 10.137.0.25:9051`). The L5b runs show the Whonix-Workstation answers are identical on base and head, which settles that the PR changes nothing for workstations.

## Why not keep it, and why not rewrite it

- Not worth a maintainer's time (C0.4) and not user-reported (C0.2): found by code analysis, no user report, no effect for Whonix-Workstation.
- Option A (rewrite the same effect with a new title) keeps a wildcard that isn't needed; option B (rename `exe-paths` to `apparmor-profiles`) broadens loopback matching the same way. Neither answers a demonstrated user problem, and both add a behaviour change (C3.3).
- Upstream context, not a stated preference: the same rename in the example profiles (nyxnor, onion-grater `ed4af1f`, 24 Oct 2022) was part of a larger change that Patrick Schleizer reverted the same day (`196c69c`, 12 files: matcher, service, AppArmor and examples). All example profiles upstream still use `exe-paths`, so this PR would make the default profile the only one that differs.
- If the key ever changes, the place to decide is onion-grater (matcher and merger), not one profile file; that is a compatibility question for the maintainer.
- The body is stale: the merger change in Whonix/onion-grater#16 it relies on is no longer part of #16 (its queued revision is the `HS_DESC` filter only).
- The original code was written by Gemini 4 Carbon (RESUBMIT-ATTRIB, lane-26 session `ses_da24c7d50ffeqTa5O5fN1XwnUJ`), so a keep would have needed a rewrite in this lane anyway.

## Outcome

No `pr-revision`, `pr-keep` or `pr-body-edit` item is queued for #11. Recommendation for the orchestrator: close #11 with a short withdrawal comment (our own PR, nobody has replied), and close #10 as not planned with one cross-reference to #11; drop the queued `RESUBMIT-V3-ISSUES-other-5-anon-gw-anonymizer-config-10` issue-edit, which would rewrite an issue that is being closed. Keep the `[bug:low]` tag; no security impact was shown. A closing comment is neither a security fix nor a reply we owe a maintainer, so I don't queue it; `PR-11/withdraw-facts.md` is the fact sheet for `prose_writer.py --kind reply` plus one `council.py --kind reply` round if the orchestrator decides to close.

The narrowed finding (the merger keeps `exe-paths`, but onion-grater does not use it to match clients) is in `TRACKER-NOTES.md` as a tracker-only note.
