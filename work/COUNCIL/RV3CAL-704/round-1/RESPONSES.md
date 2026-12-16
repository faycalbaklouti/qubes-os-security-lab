# RV3CAL-704 round 1 (plan): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Critic: GPT 6.3 Astra (another family). Result:
blocking, 2 points; both accepted. Option B stays chosen (the critic chose B too).

## Blocking

1. Fixture changes in the fix commit. Accepted, fixed in the commit layout. Three commits instead of two:
   1. `firewall: track the ICMP type of conntrack entries`: the tuple becomes `(proto, dst, dport, icmptype)`; the parser
      reads the original direction's `type=`, `is_blocked()` compares it with a rule's `icmptype`, `conntrack_drop()` passes
      it with `--icmp-type`/`--icmpv6-type`. Entries without a port are still skipped here, so nothing changes in behaviour;
      the two existing tests that spell out tuples get their fourth `None` in this commit.
   2. `firewall: fix port-range check and portless conntrack drop`: bounds compared as numbers, entries without a port kept,
      `--dport` only when there is one, `icmpv6` compared as `icmp`, port and DNS rules never match a portless entry, the
      first `dst=`, `unknown` protocols by number. No test file changes.
   3. `firewall: add tests for dropping blocked conntrack entries`: `test_011` and `test_012`.
   Each commit runs `./run-tests` and CI's shellcheck line on its own. The "fix reverted" arm (commit 2 reverted on top of
   commit 3) now differs from the "base plus tests" arm, since commit 1 stays in it.
2. Live scenario without the matching type rule. Accepted. The sequence on each package: a TCP connection to port 18080 and
   one to port 30000 and a running ping; then `drop proto=tcp dstports=2000-20000` with `drop proto=icmp icmptype=13`
   (non-matching type); then the same with `drop proto=icmp icmptype=8` (matching type); then, with a fresh ping after a
   reset, `drop proto=icmp` (no type); then `qvm-firewall reset` and new connections. Ping replies, bytes on each connection
   and the firewall qube's conntrack entries are recorded before and after each change, on the stock, patched and reverted
   packages.

## Non-blocking

1. Keep the three owners, leave `prepare_rules()`, DNS discovery and error handling alone; say why 38 changed production
   lines are needed: accepted. The count is now split over two commits; FACTS.md gives the reason per hunk.
2. Parser and deletion contract: agreed; that is the code (numeric bounds, original direction, whitespace split, number for
   `unknown`, `icmpv6` normalised only for matching, protocol name kept for deletion).
3. Range test: accepted. The test's rules and expectations stay (18080 dropped by the 2000-20000 rule, 443 by the final
   `drop` because it is outside 1024-65535, 30000 kept by the accept); the full list of deletion calls is asserted with
   `assertCountEqual`, so an extra deletion fails. FACTS.md states which rule decides each port.
4. Verification record: accepted; FACTS.md separates what ran from what is planned, names source revisions, package
   repositories, Debian as a file replacement and DNS as unit-tested only.
5. to 8. Wording of PLAN.md (the 18080 sentence, "mirrors every field", "never deletes", `drop icmptype=13` without
   `proto=icmp`, the lane history line): PLAN.md is an internal record; the corrections go into FACTS.md, from which the PR
   text is written, and every rule is written with `proto=icmp`.

`git diff --shortstat` against main before and after this round: 2 files changed, 113 insertions(+), 26 deletions(-) for the
two-commit candidate; the three-commit branch has the same final tree.
