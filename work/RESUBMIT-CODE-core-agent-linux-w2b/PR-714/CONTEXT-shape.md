# Context for the shape review: QubesOS/qubes-core-agent-linux#714, final tree

The artifact is `0001-firewall-match-IPv6-protocol-with-meta-l4proto.patch`: the one commit (1b2fef59) that would
replace the PR's single commit (0392af3d). It sits on main 573c5c05. Its tree is
ed6659f645466c148016687492c0c0deb03722a6, the same tree as the posted PR head. Only the commit message differs: it
was reworded and the tool co-author trailer is gone. This is the tree that would ship.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr714 (commit 1b2fef59). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either; search them as you like.
- The touched function in full: qubesagent/firewall.py, `NftablesWorker.prepare_rules()`, lines 501-617. The one
  changed line is 549.
- The changed test: qubesagent/test_firewall.py, `test_003_prepare_rules6` (lines 263-295), an existing test in the
  existing class. Four lines of its expected output change, nothing else.
- Where the repository already matches protocols with `meta l4proto`: network/qubes-ipv6.nft lines 11, 23 and 24,
  network/qubes-ipv4.nft lines 14 and 16, network/vif-route-qubes line 140.

## The problem

With the `ipv6` feature set on a net qube (off by default), `qubes-firewall` turns a rule with `proto=tcp`,
`proto=udp` or `proto=icmp` into `ip6 nexthdr <proto>`. That compares the Next Header field of the fixed IPv6 header.
A packet with an extension header (tested: an 8-byte Destination Options header) has the extension header's type
there, so the rule doesn't match it. `drop proto=udp` followed by `accept` lets such a packet out, and
`accept proto=udp dstports=N` followed by `drop` blocks it. Sending such a packet needs CAP_NET_RAW in the client
qube (root, which a default app qube has through passwordless sudo). No qubes-issues ticket; the PR carries the
explanation.

## What the diff contains, in full

One changed line in qubesagent/firewall.py (`' ip6 nexthdr {}'` becomes `' meta l4proto {}'`) and the four
expected-output lines of the existing test. `git diff --shortstat` against main: 2 files changed, 5 insertions(+),
5 deletions(-), for the posted head and for this commit alike.

## Results on this tree

- CI's test job commands in a Fedora 44 container (`./run-tests`, then CI's shellcheck line): 35 tests pass and
  shellcheck is clean over 113 files, on main and on this commit
  (/srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/ci-logs/).
- Three arms of `qubesagent.test_firewall` (22 tests): main with the updated test fails `test_003_prepare_rules6`,
  this commit passes, this commit with firewall.py reverted fails again
  (/srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/PR-714/three-arms-and-nft.txt).
- nft 1.1.6 loads the rules that `prepare_rules()` generates for family 6 from this commit, including
  `meta l4proto icmpv6 icmpv6 type 128` (same file).
- Live, bare-metal Qubes OS 4.3.2, firewall qube with the released qubes-core-agent 4.3.48 and then an RPM of
  v4.3.48 plus this change (firewall.py is identical on v4.3.48, release4.3 and main):
  `drop proto=udp`, `drop proto=tcp dstports=80`, `accept`: 4 packets with a Destination Options header passed
  before, 0 after. `accept proto=tcp dstports=443`, `drop`: 0 and 0. `accept proto=udp dstports=53531`, `drop`: 2
  before (plain UDP only), 4 after (plain and with the header).
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md
- A second, independent run of the same one-line change (changed line applied to the installed file, bare metal),
  with rules loaded by nft 1.0.6, 1.0.9, 1.1.1 and 1.1.3:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a2d096a0c060caea4774f7903480d92276a06fe/proofs/QubesOS__qubes-core-agent-linux__ipv6-meta-l4proto/README.md

## Mechanical gate (style-check --kind shape, on this tree)

size: 2 changed non-test code lines. test-ratio: ok. One warning, old-tests: 4 lines removed from an existing test
file. They are the expected output of `test_003_prepare_rules6`, which asserts the generated IPv6 rules, and the
generated match is the bug.

## Who wrote it

The attribution record names no author for the posted commit. Claude Fable 5.2 wrote the change again on 14 Dec
from the problem statement, as the code author; the result is the same tree.
