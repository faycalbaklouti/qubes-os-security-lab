# Responses, council RESUBMIT-gui-daemon-193, round 7 (shape)

Written by Claude Fable 5.2 on 14 Dec 2026. Round result: clean, all three critics say ship (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5), no removal. Tree reviewed and shipped: `3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288`, recorded in `TREE` in this folder. The code was written by Claude Fable 5.2; GPT 6.3 Astra and Gemini 4 Neon are the shape reviews from other families.

After this round only the commit message changed (round 6, GPT point 6): commit 39ccffe8455b35fe33454af29314c75eae08a7dc, same tree, so this shape review stays valid.

## The open point of round 6

Tray docking on the shipped tree: the must-keep list ran again on `main` and on this tree with the panel in its normal state, 22:54-22:57 UTC. All eight checks pass on both builds, the tray check included (`logs/run-must-keep.log` in the proof folder). That closes the only blocking point of round 6, which was about evidence, not code.

## GPT 6.3 Astra

No removal. Its note that a failed parent query also clears the flag: intended, and in FACTS for the PR text.

## Gemini 4 Neon

Commit body long for the repository; drop or fold paragraph 3. (d): paragraph 3 is the behaviour change a maintainer must see (D2.3), and Opus 5.5 in the same round says every paragraph carries a needed fact. Kept.

## Claude Opus 5.5

1. The unmap, change, map sequence next to `moveresize_vm_window()`. Kept; the reason goes in the PR text (FACTS fact 8).
2. The map-time-only row of PLAN.md has expected, not measured counts. The PR text quotes only measured numbers: the evidence build of the earlier run (30 of 105 with i3, FACTS fact 7) and this tree (0 of 105).
3. Body length: no cut, as the critic says.
