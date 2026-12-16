# Responses to round 2 (prose), RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405 (claude-opus-5-5, 16 Dec 2026)

Result: clean (GPT 6.3 Astra cut and reader on body.md and title.txt, 0 open points). body.md is the cut text with the two changes below; title.txt is unchanged (no title cuts).

## Cuts
All 10 body cuts taken. No fact was restored.

## Changes after the cut (one line each)
- Deleted "It sends a `qubes.Filecopy` stream with the entries you give it." (reader answer 6: skimmed; the linked packer page says what pack.py does, and the next sentence keeps the reason it is needed).
- "It omits links without telling the user." -> "That build omits links without telling the user.": after the cut, "It" followed a clause about a folder without links, so the referent was unclear (W7). Meaning unchanged.

## Reader answer 6 (other skimmed sentences)
- "The link case was never ported from the Linux sender, which left a "FIXME: symlink" comment and a disabled `S_ISLNK` block.": kept. It carries the second cause permalink, the code evidence that link handling was left undecided, which is why the issue asks the maintainer to choose.
- Disclosure sentence: kept, always stays.

## Reader answers 3-5 (title reader: "what the change does: not stated")
Not a blocking point (0 open). An issue title states the symptom, never a fix (D3.3), and this issue has no fix to state: it asks which behaviour to implement. The body reader's questions in answer 5 (silent omission, matching Linux, Windows-created links) are what the issue's question and its limitation sentence already put to the maintainer.

## Style check after the changes
`style-check --kind issue --repo QubesOS/qubes-issues --title <title.txt> body.md`: 0 failures, 0 warnings.
