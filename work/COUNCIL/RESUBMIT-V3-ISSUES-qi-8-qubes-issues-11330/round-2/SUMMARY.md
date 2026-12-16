# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 108 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 28 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The daemon exits before it shows any window of the qube." WITH "None of the qube's windows appear."
- REPLACE "This is not a security issue, because only a dom0 user or script supplies these values." WITH "This isn't a security issue: only a dom0 user or script supplies these values."
- REPLACE "9999 is a domain ID no qube uses, and `-f` keeps the daemon in the foreground." WITH "Domain ID 9999 is unused. `-f` keeps the daemon in the foreground."
- REPLACE "The empty element is rejected with an error message, and the 1000 values are read." WITH "The daemon rejects the empty element with an error message and reads all 1000 values."
- REPLACE "The first fails the `i == nelements` assertion, and the second fails a glibc malloc assertion." WITH "The first fails the `i == nelements` assertion, the second a glibc malloc assertion."
- REPLACE "It also allocates 4 bytes per value while it stores each value as an 8-byte long" WITH "It allocates 4 bytes per value but stores each as an 8-byte long"
- REPLACE "The glibc assertion only shows the abort, and the memory analysis is in the PR." WITH "The glibc assertion shows only the abort. The PR has the memory analysis."
- REPLACE "The full output, with a three-value control, is on the proof page: PROOF_URL" WITH "Full output and three-value control: PROOF_URL"

### Reader

1. This reports two crashes in `qubes-guid` when parsing a list of cardinal values supplied through `-p`. An empty element triggers a count assertion, while a list of 1000 values triggers a malloc assertion.

2. A dom0 user or script that supplies either list causes `qubes-guid` to abort. None of the affected qube's windows appear.

3. QubesOS/qubes-gui-daemon#191 rejects empty elements with exit status 1 and sets all 1000 values in the valid list.

4. The parser counts commas but skips empty elements when splitting the list. It also allocates four bytes for each eight-byte value. The specific implementation choices in the fix are not stated.

5. I'd check that the fix handles leading and trailing empty elements, preserves ordinary lists, and sets the correct values on a real qube's window. I'd also check the memory analysis in the PR and ask for the unresolved `PROOF_URL` to be replaced.

6. I would have skimmed these sentences:
   - “`-f` keeps the daemon in the foreground.”
   - “The glibc assertion shows only the abort.”
   - “The PR has the memory analysis.”

7. There is no “Testing and verification” section here. I'd open “Stock qubes-gui-daemon 4.3.20 in dom0” to check the two assertion messages, then follow the proof link for the results after the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. `qubes-guid` aborts when given a cardinal list through `-p` that contains an empty element. A long list can also trigger the abort.

2. `qubes-guid` aborts for users passing either kind of list. Which real-world configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. What length triggers the abort? How should empty elements and oversized lists be handled? Do valid lists still work?

6. None.

7. Yes, if available. I’d want to see both failures reproduced and the behavior after the fix. No testing section is visible in the supplied text.
