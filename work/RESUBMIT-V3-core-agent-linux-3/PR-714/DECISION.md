# QubesOS/qubes-core-agent-linux#714: decision

**Keep the change (same tree), written again in this lane; one commit; new commit message; title `[sec:low]`.**
Decided and written by Claude Opus 5.5 in lane RESUBMIT-V3-core-agent-linux-3 on 16 Dec 2026.

## Why the lines were written again

The posted commit 0392af3d has no known author session (attribution: `patch: unknown`). Lane
RESUBMIT-CODE-core-agent-linux-w2b wrote it again on 14 Dec; its transcript on aws2 is
`/srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/attempt-2/out.jsonl` (14 Dec 19:10-23:15 UTC, 1464 Claude Fable 5.2
and 850 Claude Opus 5.5 messages). PLAN.md (round 1) said that transcript showed only Opus 5.5: that was a
count of the lane's top-level file, which has no transcript; the attempt dirs hold it. I wrote the five lines again
here anyway; the result is the posted tree, ed6659f645466c148016687492c0c0deb03722a6, the same tree w2b produced.

## Owner note

1. Owner: `NftablesWorker.prepare_rules()` in `qubesagent/firewall.py`, which builds each rule's protocol match in one
   place; the IPv6 branch emitted `ip6 nexthdr <proto>`.
2. Existing pieces: `meta l4proto`, already used by the static rules (`network/qubes-ipv6.nft` lines 11, 23, 24,
   `qubes-ipv4.nft` 14 and 16, `vif-route-qubes` 140). No Python helper builds this match.
3. Siblings: the IPv4 branch (`ip protocol`) needs nothing; `tcp dport`/`udp dport` are unchanged.
4. Places changed: that one line, plus the four expected-output lines of `test_003_prepare_rules6`.

## Commit layout: why one commit

The test change only updates the expected output of an existing test that asserts the generated rules. Arms in the
CI container (`ci-logs/arms-714.txt`): main with the new expectations fails `test_003_prepare_rules6`; the fix with
the old expectations fails the same test; together 22/22 pass. Splitting would leave one commit red, which the same
standard forbids, so the change stays one commit. Plan round 1 asked for this exception to be shown and recorded.

## Checks (ci-logs/)

- `./run-tests` and CI's shellcheck line in the Fedora 44 CI container: main 35 OK, commit e63e968e 35 OK; shellcheck
  113 files clean on both.
- `style-check --kind commit-msg`: 0 failures; WARN prefix `firewall:`: earlier commits on firewall.py use it.
- `style-check --kind shape`: 0 failures, WARN old-tests (4 lines): they are the expected output of the generated
  match that the fix changes.
- `git diff --shortstat` against main: posted head 2 files, 5 insertions, 5 deletions; this commit the same.
- Duplication: `ip6 nexthdr` in `qubesagent/`: 2 on base (code and test), 0 on head.

## End-to-end proof

Not run again: the tree equals the posted head's, whose change was tested live on 12 Dec (proof P1: bare-metal
Qubes OS 4.3.2, stock qubes-core-agent 4.3.48 and an RPM of v4.3.48 plus this change in the firewall qube's template;
`firewall.py` is the same on v4.3.48 and main). Rows: deny-list A 4 -> 0 packets with a Destination Options header;
allow-list B 0 -> 0; allow-list C 2 -> 4 (plain UDP passes in both). Not covered: ICMPv6 rules live, other
extension headers, Debian templates.

## Kind

`[sec:low]`, confirmed by the cross-family kind review (SEC-KIND-XFAM, verdict `confirmed [sec:low]`). The held
point of that review (GPT 6.3 Astra, round 7: don't generalise the CAP_NET_RAW sentence) is answered in the new body:
it states what was observed (sent as root; an unprivileged process got EPERM) and claims no requirement.
The SEC-KIND-XFAM retitle item for #714 is superseded by this item (same title, new body); the judge should not apply
both.
