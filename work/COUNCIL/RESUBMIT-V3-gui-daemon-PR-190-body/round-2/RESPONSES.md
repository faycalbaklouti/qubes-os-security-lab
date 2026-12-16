# Responses, council RESUBMIT-V3-gui-daemon-PR-190-body, round 2 (prose, cut-only plus reader)

Author of the text: Claude Opus 5.5 (round 1's cut text, unchanged). Cut critic and reader: GPT 6.3 Astra. Result: clean, 7 cuts applied, 0 reader gaps.

## Cuts

All 7 cuts are correct shortenings and keep every claim. None removed a required fact.

## What this round didn't do

The round was run with `--question` asking for a Testing and verification fold of three to five sentences (the 15 Dec standard; it has eight) and for the semicolon in the first paragraph to end its sentence. `council.py` doesn't pass `--question` to the cut critic in prose rounds (`cut_prompt()` has no question line), so the critic only shortened sentences: the fold still has eight, and the semicolon stays.

## Reader

| Answer | Outcome |
|---|---|
| 6, skimmed: only the disclosure sentence | Kept: it always stays. |
| 5, the largest image with headers and a backlog; dom0 memory when several qubes stop reading | Covered: the 4096x4096 image arrived; the limitation sentence gives the new per-qube ceiling, and each qube has its own `qubes-guid`. |
| 7, how the `main` image clipboard was tested on 4.3.2; whether the image arrived intact | Covered: dom0 RPMs built from `main` and this commit, and the GUI agent from `main` in the test qubes. The test program in the target qube reports what its clipboard holds (`IMAGE 2560x1600`); the proof page has it. |

## Next step

The text is written again by `prose_writer.py` in a clean context (D2.9: regenerate, don't edit), from PR-190/FACTS.md with its testing section rearranged into five one-sentence slots. Round 3, the last, is a cut-only round on that draft.
