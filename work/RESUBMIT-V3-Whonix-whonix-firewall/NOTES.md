# Lane notes: RESUBMIT-V3-Whonix-whonix-firewall

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:25Z
guide read: no repository guide for Whonix/whonix-firewall (not in qubes-code-quality references/repos/ on aws2, nor in
STYLE-*/repos/ on aws; checked 2026-12-16T05:22Z); conventions from the repository's history, CONTRIBUTING.md and
.github/workflows/local-firewall-tests.yml; nearest family reference references/repos/qubes-core-admin-addon-whonix.md.
model of this session: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 constrained; every assistant message of this
lane's transcript /srv/lanes/RESUBMIT-V3-Whonix-whonix-firewall/out.jsonl is from this model).

## Reproduction on current master (C1.1)
master 919cbd6973baddadbe5de26a5b292d3c031c22db (tag 19.6-1). The generated workstation-default ruleset holds
`add rule inet filter output ip protocol != tcp counter reject` followed by `counter accept` (ci/out/base/,
rulesets/stock-full.nft). The live reproduction of IPv6 UDP and ICMPv6 arriving at the gateway is in the 13 Dec proof
(proofs/Whonix__whonix-firewall__22 at c6c16a53) and in this lane's live run if it completed (see SUMMARY.md).

## Duplication counts (C3.7)
- five-type ND accept rule text: 4 places on base (workstation input, gateway output, host output, firewall-common
  input), 5 on head. Reason: the same one-line rule in a fifth chain; a shared helper for one line would touch three
  unrelated scripts (C3.2, C1.6). Generated rulesets repeat it by nature (style-check same-stmt WARN x3).
- `ip protocol != tcp`: 1 on base, 0 on head. `meta l4proto != tcp`: 0 on base, 1 on head.

## Size (C3.1, C6.4)
- non-test code lines (script only): old head ce33b36f +5/-1, rework +3/-1.
- shortstat vs master: old head `2 files changed, 7 insertions(+), 3 deletions(-)`; rework
  `5 files changed, 20 insertions(+), 6 deletions(-)`. Growth: three generated rulesets (+2/-1 each, repository
  convention) and the order check (+11/-2). No maintainer comment asked for a smaller change.

## Review triage (C3.8)
- round 1 (plan): order check strengthened (a); restricted-mode effect stated and checked (a); folds planned (a);
  narrowing ND to full mode rejected with evidence (d).
- round 2 (patch): check now pins the full ND rule and verdict (a), shortstat +2 test lines; restricted-mode ND kept
  with evidence (d); live run added (a).
- round 3 (shape): shrink, drop nd-router-advert and nd-redirect. Round cap reached: held for the orchestrator; the
  three-type alternative is prepared on branch rework-3type (tree 935a8d0e).

## style-check WARN answers (shape, final tree)
- same-stmt x3 (test-output/new/workstation-*.nft): generated rulesets, each holds the rule once; not code.
- old-tests: the two removed test lines are the IPv4-only assertion, replaced by the order check that covers it.

## Session of 16 Dec 07:18Z (resume after GRANT-ROUND-4)
skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality 2026-12-16T07:20Z (clear-human-communication rules applied from the earlier load; no compaction in this session)
model of this session: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; all assistant messages)
- Round 4 shape on tree 935a8d0e: ship. Review triage: no findings to fix; shortstat unchanged (20+/6-).
- Duplication counts on the final tree: three-type ND rule text 0 on base, 1 on head (new, narrower policy than the
  five-type rule, 4 places on base and head); ip protocol != tcp 1 -> 0; meta l4proto != tcp 0 -> 1.
- Live run done on the main lab (see SUMMARY.md); body round clean; item queued.
