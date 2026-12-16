# Prose round 1 responses, RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body

Text written by Claude Opus 5.5 through `prose_writer.py` (clean context; MODEL.txt `claude-opus-5-5`), from PR-2/FACTS.md, the final diff and three merged QubesOS PR bodies (PR-2/examples/SOURCES.md). Before this round the lane moved `Fixes #1` below the folds and added the closing sentence, so the round saw the text as it would be posted. Cut critic and reader: GPT 6.3 Astra. Result: clean, 19 cuts applied, lead restated.

- Cut text taken as the text.
- Deleted the sentences the reader quoted in answer 6 that hold no required fact: "The script extracted the entire archive.", "The check rejected symlinks but allowed hard links." and "A separate commit adds one test per case.". The closing sentence stays, as the rules say.
- Fixed a leading space left by a deletion.
- Replaced the lane's own closing sentence with a shorter one-sentence form that passes the checker (no model names: the checker accepts them only in a `Models used:` line, and the proof page lists the model for each step).
- Reader answer 5 asked whether the root group is limited to root: on a stock dom0 it has no members (`dom0-facts.out`, added to the proof page).
- The testing fold still had eight sentences after this round (standard: three to five), so a second round followed.
