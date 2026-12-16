# Responses, round 4 (issue), RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238

Author: claude-opus-5-5. Result: clean (0 open reader points).

- Body: took cut-body.md (9 cuts) as the text. The security grounds (compromised client qube, dom0 `qvm-firewall` policy bypassed, only users with a DNS rule using `proto=`, live forwarding on bare-metal Qubes OS 4.3.2) stay in point 1.
- Reader answer 6: deleted "The Linux sys-firewall behaves differently."; the docs quote after it carries the point. Kept "My Python probe sent UDP to the same address and port." because the decisive lines come from that probe, not from the pasted shell command, which a reviewer would otherwise assume was the tested one. The disclosure sentence stays.
- Kept the numbering 1/2 because palainp's #243 refers to "the first point in #238" and "the second point in issue #238".
- Title: took cut-title.txt (deleted "firewall" and "client") and closed the two double spaces the deletions left.
- Reader notes on the title (rule syntax, IPv6, versions) are answered in the body; a title can't carry them (D3.3).
- Restored a required fact the cut removed: the cut merged "I tested this on bare-metal Qubes OS 4.3.2." into "On bare-metal Qubes OS 4.3.2, main ...", which dropped what was shown from the security grounds (style-check FAIL security-grounds). The sentence now reads "I tested this on bare-metal Qubes OS 4.3.2: main (`80bdb884`) forwarded ...". Nothing else was restored.
