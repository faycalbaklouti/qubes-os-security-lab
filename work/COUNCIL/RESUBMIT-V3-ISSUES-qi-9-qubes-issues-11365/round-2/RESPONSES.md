# Round 2 (prose) responses: RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365
Critic: GPT 6.3 Astra (cut and reader). Author: Claude Opus 5.5.

## body.md (reader: 0 blocking points)
- All 7 cuts accepted; trailing spaces removed.
- Reader answer 6, "`qvm-clone` copying the IP is expected.": deleted. The Brief summary already presents the clone as the usual way to get there, and Expected cites marmarek's rule.
- Reader answer 6, workaround: kept (Additional information carries the workaround, D3.7).
- Reader answer 6, disclosure: kept (always stays).
- Reader answers 5 and 7 (concurrent starts, reconnects, sequential use): the PR QubesOS/qubes-core-admin#1011 and its proof page carry these; the issue points there.

## title.txt (reader: 1 open point, "what the change does: not stated")
Rejected, and the title change is dropped. An issue title never states the fix (D3.3), so the title reader can't find it in any title. The current title was renamed on 14 Dec, as unman asked, to use "manually set IP". It states the symptom, and the body now follows marmarek's framing. A second rename isn't worth one more round. So the title stays as it is, and round 3 judges body.md alone. Round 1 point 4 (title) is reopened by this decision: the live title keeps the clone scenario and "NetVM", which describe the reproduced case correctly.
