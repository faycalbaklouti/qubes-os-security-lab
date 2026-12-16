# Prose round 3 responses, RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body

Input: the round-2 cut text with "I showed this" restored. Context: FACTS.md, prose-standard.md (the 15 Dec rules: fold of three to five sentences, no code in sentence 1, security grounds first) and the final diff. Cut critic and reader: GPT 6.3 Astra. Result: clean, 15 cuts applied, lead restated. This is the last prose round; PR-2/body.md is its cut text with the four edits below.

- Restored "I showed this" again: this round removed it a second time, and it carries the "what was shown" part of the security grounds.
- Undid one replacement that changed a claim: "disposable" for "throwaway". In Qubes OS a disposable is a specific kind of qube; the test qube was an ordinary throwaway AppVM.
- Deleted the bullet whose first two sentences the reader quoted in answer 6 (how the old check piped the listing into grep). Its third sentence began "Either way" and can't stand without them. None of the three holds a required fact, and the commit message and docstring keep that explanation.
- Fixed a double space left by a deletion.
- The testing fold is now five sentences and the proof link, which meets the standard.
- Reader answer 5 asked again about the root group (it has no members on a stock dom0, on the proof page) and why setuid bits are kept (the PR doesn't change ownership or modes, and only root can reach them; on the proof page).

`style-check --kind pr-body` on body.md: 0 failures, 4 warnings, answered in the lane SUMMARY.md.
