# QubesOS/qubes-core-agent-linux#714: decision

**Keep the code.** The tree stays ed6659f645466c148016687492c0c0deb03722a6, the tree of the posted head 0392af3d.
The commit message was written again and the tool co-author trailer is gone (commit 1b2fef59, same author, unsigned).

Decided by Claude Fable 5.2 as code author on 14 Dec 2026. The attribution record names no author for the posted
commit, so I wrote the change again from the problem statement before comparing: the result is the same tree, byte
for byte.

## What the PR is for

With the `ipv6` feature set on a net qube, a firewall rule with `proto=` doesn't match an IPv6 packet that carries an
extension header. `drop proto=udp` followed by `accept` lets such a packet out; `accept proto=udp dstports=N` followed
by `drop` blocks it. The title carries `[bug:low]`; a judge holds a separate item about the kind (see FACTS.md).

## Why the code stays

1. Owner. `NftablesWorker.prepare_rules()` (qubesagent/firewall.py lines 501-617) turns dom0's rules into nft text.
   The protocol match is built in one place, line 549 for IPv6, next to the IPv4 one at line 545. That line is the
   bug: `ip6 nexthdr` compares the Next Header field of the fixed header.
2. What it reuses. `meta l4proto`, the match the repository's static rule files already use: network/qubes-ipv6.nft
   lines 11, 23 and 24, network/qubes-ipv4.nft lines 14 and 16, network/vif-route-qubes line 140. No helper builds
   this match in Python, so there is none to call.
3. Siblings. The IPv4 branch needs no change: IPv4 has no extension headers and `ip protocol` is right there. The
   `tcp dport` and `udp dport` matches add nft's own transport-protocol check and are untouched.
4. Size. 2 files changed, 5 insertions, 5 deletions: one line of code and the four expected-output lines of the one
   test that asserts the generated IPv6 rules. There is no smaller fix.
5. One place per idea. `ip6 nexthdr`: 1 place on base, 0 on head. `meta l4proto` in qubesagent/: 0 on base, 1 on
   head.
6. Tests. The existing test `TestNftablesWorker.test_003_prepare_rules6` covers the behaviour; its expected output
   changes because the generated match is the bug. No new test class, no new fixture.

## What I checked on this tree

- `./run-tests` (35 tests) and CI's shellcheck line (113 files) in a Fedora 44 container, on main 573c5c05 and on the
  commit: both pass (ci-logs/main-573c5c05.txt, ci-logs/pr714-1b2fef59.txt).
- Three arms of `qubesagent.test_firewall` (22 tests): main with the updated test fails `test_003_prepare_rules6`,
  the commit passes, the commit with firewall.py reverted fails again (three-arms-and-nft.txt).
- nft 1.1.6 loads the IPv6 rules that `prepare_rules()` generates from the commit, among them
  `meta l4proto icmpv6 icmpv6 type 128` (same file).
- The posted head's tree equals this commit's tree: the PR's diff applied to main gives ed6659f6.
- `style-check --kind commit-msg`: no failure. One warning: the prefix `firewall:` is not in the checker's list; 12
  earlier commits on firewall.py use it.
- `style-check --kind shape`: 2 changed non-test code lines. One warning, old-tests: 4 lines removed from an existing
  test file. They are the expected output of `test_003_prepare_rules6`, and the generated match is the bug.

The live proof on Qubes OS 4.3.2 was made for this exact tree on 12 Dec (FACTS.md) and was not run again.

## Shape review

Council RCALW2B-714, `--kind shape`, on tree ed6659f645466c148016687492c0c0deb03722a6. Round 1 was stopped without a
result after 2 h 40 min, because its third critic never got a slot on the shared host; its two answers (GPT 6.3 Astra,
Claude Opus 5.5) said ship. Round 2: clean. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon said ship; Claude Opus 5.5
gave no answer. All three valid reviews are from other model families than the code's author. Every point is
answered in round-2/RESPONSES.md.

## Size

`git diff --shortstat` against main: posted head 2 files changed, 5 insertions(+), 5 deletions(-); this commit the
same.
