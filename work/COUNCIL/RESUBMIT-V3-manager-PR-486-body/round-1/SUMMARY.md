# Council RESUBMIT-V3-manager-PR-486-body, round 1 (prose, QubesOS/qubes-manager), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-manager-PR-486-body/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When the source qube is named, say, `debian-12.1-dvm`, the suggested clone name can't be edited." WITH "A dot in the source name prevents editing the suggested clone name."
- REPLACE "Typing over the whole preselected name works, which is why the issue looked intermittent." WITH "Replacing the preselected name works."
- REPLACE "In the search box, typing a dot does nothing, so a qube with a dot in its name can't be searched for by its full name." WITH "The search box ignores dots, so you can't search for those qubes by their full names."
- REPLACE "The name field in Qube Settings has the same pattern, but it is always disabled and renames go through a dialog without a validator, so I left it alone." WITH "Qube Settings uses the same pattern, but its name field is always disabled and the rename dialog has no validator."
- DELETE "The second commit adds two tests that fail without the fix."
- REPLACE "I ran this live on Qubes OS 4.3.2 in a virtual machine, with the official qubes-manager 4.3.25-1 and then 4.3.25 rebuilt with the fix commit." WITH "I tested on a Qubes OS 4.3.2 VM with the official qubes-manager 4.3.25-1, then 4.3.25 rebuilt with the fix."
- REPLACE "Before (the name did not change) and after (the name was edited); the screenshots show the lab's own qube names:" WITH "The before and after screenshots show the lab's own qube names:"
- REPLACE "Unit tests on main with only the new tests (fix reverted):" WITH "Unit tests on main with the new tests and no fix:"
- REPLACE "Live, with the commit, after clicking OK in the clone dialog:" WITH "Live with the fix, after clicking OK:"

### Reader

1. Qube Manager rejects dots in two places even though they're valid in qube names. This fixes editing suggested clone names and searching for qubes by their full names.

2. Users cloning a qube with a dot in its name can't edit the suggested name while keeping the dot. Users searching for such a qube can't enter its full name because the search box ignores dots.

3. It adds `.` to the allowed characters in both validators.

4. Both validators exclude a valid character. Qube Settings needs no change because its name field is disabled and the rename dialog has no validator.

5. I'd check that both fields accept dots, that editing the suggested clone name works without replacing it, and that searching treats dots literally. I'd also check that the validators still reject invalid characters.

6. I would have skimmed these two sentences:
   - “Replacing the preselected name works.”
   - “Written with AI assistance: a user reported the bug, and an AI model wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.”

7. Yes. I'd want to see that the tests exercised actual typing and editing in both widgets, since accepting a complete name alone wouldn't prove that the editing problem is fixed.
