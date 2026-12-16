# RESPONSES round 3 (prose) - mirage/mirage-tcpip#545

Text: the round-2 cut text with the fixes listed in round-2/RESPONSES.md (Claude Fable 5.1 draft, Claude Opus 5.5 edits). Critic: GPT 6.3 Astra.

## Cuts
All 8 cuts are taken. The cut text is kept as the candidate body (ISSUE-mirage-tcpip-545/body.md, byte for byte, unchanged after the cut). No required fact was removed: the six packet shapes, the cause permalink, the expected behaviour, the untested scope and the proof link are all still there.

## Reader (RESULT blocking, 1 open point)
- Answer 3, "What does the change do? Not stated. This is a bug report, with no proposed patch." NOT FIXED, and this is why the item is held. The question asks about a change, and this issue deliberately proposes none. Round 1's critic blocked offering the bounds-check patch without an end-to-end run, and I accepted that. The reader restated the wanted behaviour correctly under answer 4 ("drop malformed packets consistently with the rest of the stack"), so the text does carry it. The only way to clear answer 3 is to describe a fix (bounds checks in the extension-header and NDP option walkers), which reverses the round-1 decision. That choice is the orchestrator's, so the item is held, not queued, after the third round.
- Answer 4. Fine as is ("Not stated" is allowed). The reader found the expected behaviour.
- Answer 5 (regression tests, valid packets, receive loop keeps running). NO CHANGE. These are review questions for a future fix. The fold already shows the valid echo request control.
- Answer 6, skimmed sentences: "Any such packet ... triggers this." holds who hits it, and "I checked main at 6147c0c, not older releases." holds the affected release. Both are required facts and stay. The AI disclosure stays.
- Answer 7. NO CHANGE. The fold holds the harness output the reader would open.
