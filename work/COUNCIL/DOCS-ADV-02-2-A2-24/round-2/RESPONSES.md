# Page 24, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "If you enabled it, write each qube's firewall as an allow-list, as [Workaround](#workaround) describes.".
1. Rejected: REPLACE "It is still worth fixing: users may believe a qube is restricted when its firewall silently lets traffic through.". The brief asks each page to say why it is still worth fixing; "It is still worth fixing:" stays.
2. Accepted: DELETE "Placed outside the QSB folder by the third review pass.".
3. Accepted: REPLACE "One line: match the protocol with `meta l4proto`, as the pull request does".
4. Accepted: REPLACE "Allow-list rule sets are not bypassed.".
5. Accepted: REPLACE "Both checks are safe in dom0. The first lists qubes with the `ipv6` feature set. The second marks qubes with protocol `drop` rules as `CH...".
6. Accepted with a change: REPLACE "The fix changes one line in `qubesagent/firewall.py:549`. It builds the rule with `' meta l4proto {}'.format(proto)` instead of `' ip6 ne...", applied as "At `qubesagent/firewall.py:549`, the fix replaces `' ip6 nexthdr {}'.format(proto)` with `' meta l4proto {}'.format(proto)`.". Shorter, as proposed, but the exact strings of the old and new rule code stay: they are facts of the fix that the old page gave.
7. Accepted: DELETE "With the released `qubes-core-agent-4.3.48`, 4 PadN packets passed the two `drop` rules. With the fix, 0 did.".
8. Rejected: DELETE "The rules were `drop proto=udp`, `drop proto=tcp dstports=80` and `accept` in the first row. The other rows used `accept proto=tcp dstpor...". The table now names the rules in plain words, so this sentence is the only place where the exact rule syntax of the live test (what a user types in `qvm-firewall`) appears. It stays.
9. Accepted: REPLACE "To re-run it from a clone of this repository:".
10. Accepted: REPLACE "The pull request has carried that tag since 16 December 2026 and opens with the security grounds.".

## Reader

The reader restated the lead. Answer 5 found a real error in the round-2 text: it said the UDP packets went to port 80. The proof shows UDP went to port 53531 and TCP SYN to port 80, and the sentence now says so (this goes through round 3). The self-check paragraph already says a qube marked `CHECK` is affected only if IPv6 is on and the `drop` comes before an `accept`, so it identifies candidates for manual inspection. The page states that no ICMPv6 packets were sent live and that only the PadN header was tried.

Answer 6: the quoted sentences all hold facts the page must keep (the audit's tag and date, the placement reason, the file path, the withdrawn patch, the independent re-run, the control-flow result and scope, the corrections). They stay.

Answer 7: a Testing and verification fold is a PR convention (D2.6) and doesn't apply here.

## Other changes after this round

The port fix described above. Round 3 reviews the result.
