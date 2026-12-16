# Responses to round 2 (prose), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376 (claude-opus-5-5, 16 Dec 2026)

Result: blocking (1 open reader point, on the title only); body reader restated the lead. body.md is the cut text with the changes below.

## Cuts
All 10 body cuts taken, with three corrections where a cut changed a fact:
- Summary cut "This also happens when NetworkManager changes DNS on a network switch ...": that case was not tested (the body says so, and the reader caught the contradiction in answer 5). Now "This also happens when the server is removed and the net qube should drop DNS."
- "The fix PR confirmed delivery ...": vague; now "The test record of the fix PR shows the packets arriving, with stand-in DNS servers at both addresses ...". Same facts.
- Fold cut "After step 5, conntrack still lists the same entry to 192.0.2.53:" was followed by the rule line only. Now "After step 5:" with the rule line and the conntrack line, both verbatim from run.log.
Title cut ("the old server") taken.

## Reader answer 6 (skimmed sentences)
- "Upstream main has the same code.": kept, the affected-releases fact (D3.7), checked on 573c5c05, which is still main.
- Step 2 explanation: kept; without it the steps look arbitrary and the server set on eth0 is ignored (dns-source.txt on the proof page).
- "Afterwards, remove the two qubes.": deleted.
- "Its reply direction shows the destination.": kept; it is why an [UNREPLIED] entry proves where the packets go.
- Disclosure: kept.

## Reader answer 5
TCP, IPv6 and a real NetworkManager switch are questions for QubesOS/qubes-core-agent-linux#711; the body already says IPv6 and NetworkManager were not tested.

## Title reader (answers 3 and 4 "not stated")
Rejected, with evidence. An issue title states the symptom and never the fix (description skill D3.3, "Never the fix"); human qubes-issues titles such as #10568 "Qube Manager crashes when it is running while updating qubes" state no change either. The fix is named in the body, where the body reader restated it (answer 3). The title cut is taken.

Round 3 runs on body.md with title.txt as context, since the only open point is on the title and is rejected above.
