# RESPONSES round 2 (prose), RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85

Result: clean (cut pass and reader by openai/gpt-6.3-astra). The final body is cut-body.md with two whitespace fixes only: a trailing space removed after the first paragraph and a double space after "4." reduced to one. No word changed, no fact restored.

## Cuts
All 11 cuts accepted as applied.

## Reader
- Answer 6 quoted "#84 proposes fixes for the three parsing bugs ..." as skimmable. Kept: it is the required reference that tells the maintainer which items are already covered and why only these four are asked.
- Answer 6 quoted "Since #45, `RExec` closes the connection on unknown messages instead of raising." Kept: question 2 ("Should `start_connection` do the same?") refers to it; without it the question has no antecedent.
- Answer 6 quoted the disclosure sentence. Kept: it always stays.
- Answer 5 (would `Eof` on a malformed exit code make a failed service look successful?) is a fair design point for the maintainers; the question already offers "leave it alone", so no change.
- Answer 7: no testing spoiler needed in a question issue; the fold is the one trace fold D3.7 asks for. No change.
