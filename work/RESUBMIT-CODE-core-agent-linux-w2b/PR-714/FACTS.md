# Facts for the text of QubesOS/qubes-core-agent-linux#714 (code kept, 14 Dec 2026)

For the prose step. Written by Claude Fable 5.2 on 14 Dec 2026 from the final diff (commit `1b2fef59`, tree
`ed6659f6`), the two published proof pages and their logs. The thread was read at 21:26 UTC.

Each line is one fact with a suggested place: V visible, F fold, P proof folder only, X drop. The letter in brackets
is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference.

Proof pages (already published, both made on this exact change):

- P1, packages built and installed, three rule sets:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md
- P2, a second run, nft versions and the privilege check:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a2d096a0c060caea4774f7903480d92276a06fe/proofs/QubesOS__qubes-core-agent-linux__ipv6-meta-l4proto/README.md

## The change as it is now

- Commit `1b2fef59` on `main` `573c5c05`, tree `ed6659f645466c148016687492c0c0deb03722a6`. The tree is the one of the PR
  head `0392af3d`; only the commit message differs (written again, the tool co-author trailer is gone).
- Diff against `main`: 2 files, 5 insertions, 5 deletions. One line in `qubesagent/firewall.py`
  (`ip6 nexthdr` becomes `meta l4proto`) and four expected-output lines of the existing test
  `test_003_prepare_rules6`.
- Commit subject, unchanged: "firewall: match IPv6 protocol with meta l4proto". The PR title is that subject plus the
  tag.
- Commit message: `PR-714/commit-msg.txt`. Its first sentence names no file or function, so the text may start from
  it (D2.1).

## Kind: facts for the judge, not a decision

The title carries `[bug:low]`. A judge holds an item that would change it to `sec` with a grounds paragraph
(JUDGE-QUEUE `held/SEC-KIND-XFAM-QubesOS-qubes-core-agent-linux-714.md`): one sentence of that paragraph claimed
more than was tested. This lane changes neither. The evidence for each slot:

| Slot | Fact | Source |
|---|---|---|
| Attacker | A compromised qube whose firewall rules dom0 set. It needs root in the qube: the test set the header with `setsockopt(IPV6_DSTOPTS)`, which an unprivileged process is refused (EPERM). A default app qube has passwordless root. | P2 `unprivileged-setsockopt.log`; P1 README, "Correction" |
| Boundary | The firewall rules that dom0 sets for the qube and its net qube enforces. | P1 `fw24-before.txt` |
| Precondition | The `ipv6` feature is set on the net qube (off by default), and the rules are of the form "drop this protocol, accept the rest". With an allow-list ("accept this, drop the rest") the same mismatch blocks the packet instead. | P1 README, table rows A and B/C |
| Shown | Bare-metal Qubes OS 4.3.2, qubes-core-agent 4.3.48: with `drop proto=udp`, `drop proto=tcp dstports=80`, `accept`, 4 packets with an 8-byte Destination Options header passed (UDP and TCP port 80). With the change: 0. | P1 README "Result" |

Only the Destination Options header with a PadN option was sent. Don't write "any extension header" for what was
tested.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | With IPv6 enabled on a net qube, a firewall rule with `proto=` doesn't match an IPv6 packet that carries an extension header. | V [S] | P1 README, first paragraph |
| 2 | Two effects: `drop proto=udp` followed by `accept` lets such a packet out, and `accept proto=udp dstports=N` followed by `drop` blocks a legitimate one. | V [S] | P1 README "Result", rows A and C |
| 3 | Who: net qubes with the `ipv6` feature set, which is off by default. | V [S], a few words | P1 README |
| 4 | Cause: the generated rule uses `ip6 nexthdr <proto>`, which compares the Next Header field of the fixed IPv6 header. With an extension header that field holds the extension header's type. | V [C] | diff; P2 README, bytecode table |
| 5 | The change: the rule uses `meta l4proto <proto>`, which matches the transport protocol after the extension headers. | V [W] | diff |
| 6 | Why this match: the repository's static rule files already use it (`qubes-ipv6.nft`, `qubes-ipv4.nft`, `vif-route-qubes`). | V [W], one clause | repository, `network/qubes-ipv6.nft` lines 11, 23, 24 |
| 7 | Live result, P1 table: rules A (`drop proto=udp`, `drop proto=tcp dstports=80`, `accept`): 4 packets with the header passed before, 0 after. Rules B (`accept proto=tcp dstports=443`, `drop`): 0 and 0. Rules C (`accept proto=udp dstports=53531`, `drop`): 2 before (plain UDP only), 4 after (plain and with the header). | V [T], with the table | P1 README "Result", `fw24-before.txt`, `fw24-after.txt` |
| 8 | How it was installed: an RPM built from v4.3.48 plus the change, in the firewall qube's template. `firewall.py` is identical on v4.3.48, release4.3 and main. | V [T], a few words | P1 README "Environment" |
| 9 | Unit test: the existing `test_003_prepare_rules6` fails on `main` with the updated expected output, passes with the change, and fails again with `firewall.py` reverted (22 tests in the module). | V [T], one clause | lane folder `PR-714/three-arms-and-nft.txt`; P1 `unit-firewall.txt`, `unit-main.txt` |
| 10 | The generated rules load with nft 1.0.6 (Debian 12), 1.0.9 (Fedora 41), 1.1.1 (Fedora 42), 1.1.3 (Debian 13) and 1.1.6 (Fedora 44), including `meta l4proto icmpv6 icmpv6 type 128`. | F | P2 `distro-nft-versions.log`; `PR-714/three-arms-and-nft.txt` |
| 11 | A second bare-metal run, with the one line changed in the installed file: 1 packet with the header passed `drop proto=udp`, `accept` before, 0 after; plain UDP unchanged. | P | P2 README "Result" |
| 12 | Sending the tested packets needed root in the client qube: an unprivileged `setsockopt(IPV6_DSTOPTS)` gets EPERM. | V only in the grounds, if the kind becomes `sec`; else P | P2 `unprivileged-setsockopt.log` |
| 13 | Repository checks: `./run-tests` 35 tests pass and CI's shellcheck line is clean, on `main` and on the commit. | F | lane folder `PR-714/ci-logs/` |
| 14 | Not run live: ICMPv6 rules (the unit test and the nft load cover the generated rule), other extension headers than Destination Options, and Debian templates. | V [L], one sentence | P1 "Not covered", P2 "Not covered" |
| 15 | Test system: bare metal, Xen 4.19.6, KSM off. Nothing measured depends on timing or memory. | X in the visible text (D2.5); the release only | P1 README "Environment" |
| 16 | No qubes-issues ticket exists; the PR carries the explanation. | X | - |
| 17 | Proof link: P1, one link. P2 can be named in a fold. | V [R] | - |

Visible limit: fact 14 is the one limitation sentence.

## One example (D1.3)

The table of fact 7 (three rows, from P1):

| Client rules | qubes-core-agent 4.3.48 | with this change |
|---|---|---|
| `drop proto=udp`, `drop proto=tcp dstports=80`, `accept` | 4 packets with a Destination Options header pass | 0 |
| `accept proto=tcp dstports=443`, `drop` | 0 | 0 |
| `accept proto=udp dstports=53531`, `drop` | 2 (plain UDP only) | 4 (plain and with the header) |

## Folds

The body on the PR has the before and after runs as folds. They are right for this tree. To fix in them: the qube
names `e2e-b2b-cli`, `e2e-b2b-fw`, `e2e-b2b-net` and `e2e-b2b-tpl` (name them `client`, `sys-firewall`, `sys-net`
and the template), and the `boot_id` in the header line (D2.5).

## What the body on the PR says that needs to change

Read at 21:26 UTC (`snap/latest/body-714.md`, 11,666 characters). Write the text again from this list (D2.9).

- The lab names in the folds, as above.
- The `Models used:` line is missing.
- If the kind changes to `sec`, the grounds paragraph comes first and says what was tested, not more (the held
  item's point).

## Model record for the `Models used:` line

| Step | Model | Source of the record |
|---|---|---|
| finding | unknown: the record names the audit lane of 1 Dec but not its model | `RESUBMIT-ATTRIB/attribution.json`, entry for this PR, "unknown" |
| verification | Kimi K3 (verdict of 1 Dec); the live runs of 12 Dec are by the sessions that made P1 and P2, whose models the entry doesn't name; Claude Fable 5.2 (three arms, nft load and tree comparison, 14 Dec) | same entry; this lane |
| patch | Claude Fable 5.2: written again from the problem statement on 14 Dec, same tree as the posted commit, whose author the record doesn't name | this lane; same entry, "unknown" |
| review | Claude Opus 5.5 (judge, 12 Dec); GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (shape round, 14 Dec) | same entry; council RCALW2B-714 round 2 |
| text | the model of the prose step. The body now on the PR is by Claude Opus 5.5. | same entry |

Suggested line, with the open steps marked: `Models used: finding by an audit session whose model was not recorded,
verification by Kimi K3 and Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4
Neon and Gemini 4 Carbon, text by <model>.`

## State of the thread

Read from the hourly snapshot taken at 21:26 UTC on 14 Dec 2026: open, not a draft, head `0392af3d`, base `main`. No
review, no review comment and no comment by a person; the only comment is the Codecov bot's.
