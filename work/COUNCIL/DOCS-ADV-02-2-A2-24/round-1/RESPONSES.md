# Page 24, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "When IPv6 is enabled for a net qube, a firewall rule that drops UDP or TCP for a qube doesn't match packets that carry an IPv6 extension ...".
1. Rejected: REPLACE "This audit reports the bug upstream as a security issue: its pull request [QubesOS/qubes-core-agent-linux#714][pr714] has carried the tag...". The cut wording reads as if upstream gave the `[sec:low]` tag. The tag is this audit's own (PLAN.md version 3, round-2 response 2), so the sentence keeps "This audit reports the bug upstream as a security issue".
2. Accepted: REPLACE "The page is in this folder because a default installation is not affected: IPv6 is off unless you opt in, and allow-list rule sets fail c...".
3. Accepted with a change: REPLACE "It is still worth fixing, because a firewall rule that silently stops matching leaves the user believing a qube is restricted when it isn't.", applied as "It is still worth fixing: users may believe a qube is restricted when its firewall silently lets traffic through.". The brief asks each page to say why it is still worth fixing, so the sentence keeps "It is still worth fixing:" in front of the critic's wording.
4. Accepted: REPLACE "This holds for all three protocols (`proto=tcp`, `proto=udp`, `proto=icmp`).".
5. Accepted: REPLACE "The test reads only byte 6 of the outer IPv6 header. It does **not** walk past IPv6 extension headers.".
6. Accepted: DELETE "Examples are `drop proto=udp` and `drop proto=tcp dstports=80`.".
7. Accepted: REPLACE "The same mismatch also breaks allow-lists the other way. An `accept proto=udp dstports=N` rule drops UDP packets that carry the header, w...".
8. Accepted: REPLACE "Sending these packets needs `CAP_NET_RAW`. As a normal user, `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`. A default app qube gives root...".
9. Accepted: DELETE "The audit found the bug in these versions:".
10. Accepted: REPLACE "Both checks are safe to run in dom0. The first lists every qube with the `ipv6` feature set. The second prints `CHECK` and the name of ea...".
11. Accepted: REPLACE "A qube that the second check lists is affected when its net qube has IPv6 enabled and the `drop` rule comes before an `accept`.".
12. Accepted: DELETE "Pull request [#714][pr714] carries the same change.".
13. Accepted: REPLACE "Before that, the bug was shown with `ip netns` in isolated Linux kernel network namespaces.".
14. Accepted: DELETE "The sysctl doesn't help.".
15. Accepted: DELETE "Connection tracking doesn't help either.".
16. Accepted: REPLACE "A separate check asked whether these firewall bugs could also give an attacker control of a program's instruction pointer (`RIP`), or rea...".
17. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
18. Accepted: REPLACE "On 18 December 2026 the tag was corrected. The page said the pull request is rated `[bug:low]`. Since 16 December 2026 its title carries ...".
19. Accepted: REPLACE "Finding ID, the third-pass review and the reproducer (links)".

## Reader

The reader restated the lead (answers 1 to 4). Answer 5 asked what the live test sent and whether ICMPv6 was covered: the page now says, from the linked proof, that each run sent two rounds of plain UDP and TCP SYN packets to port 80, each also with a PadN header, and that no ICMPv6 packets were sent (a unit test covers the generated rule). The question about advisory 49 is answered by the page: default protection rests on disabled forwarding and `qubes-antispoof.nft`, and the page names the advisory 49 finding.

Answer 6 (sentences skimmed): "Unpatched, these bugs can let unwanted packets through." was deleted, as it holds no fact the page doesn't already state. The other quoted sentences stay because each holds a fact the page must keep: the tag and its date, the maintainers' silence, the placement reason, the file identity (md5 and path), the exact rules of the live table, the verifier's independent re-run, the control-flow result and its scope, the dated corrections, and the model line (the disclosure always stays).

Answer 7: a Testing and verification fold is a PR convention (D2.6) and doesn't apply to this tracker page.

## Other changes after this round

Two sentences were added from the linked live proof (packets sent, ICMPv6 not sent live); they go through round 2.
