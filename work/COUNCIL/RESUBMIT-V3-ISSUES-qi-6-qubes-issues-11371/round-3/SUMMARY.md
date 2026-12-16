# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 127 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 2 | 36 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If a disposable template uses a GUI or audio qube other than the system default, its disposables also get the tags for the default ones. Named and unnamed disposables get `guivm-<default>` and `audiovm-<default>` in addition to their own GUI and audio tags." WITH "If a disposable template uses a non-default GUI or audio qube, named and unnamed disposables get both the template's tags and the corresponding system default tags."
- REPLACE "`test-disp` also has `guivm-dom0` and `audiovm-dom0` despite both settings being `gui-test`." WITH "`test-disp` also has `guivm-dom0` and `audiovm-dom0`."
- REPLACE "Copying the template's properties afterwards doesn't fire the property-set event that would remove the old tag." WITH "Copying the template's properties skips the property-set event that removes the old tag."
- REPLACE "The audio extension works the same way." WITH "So does the audio extension."
- REPLACE "On a bare-metal R4.3.2 dom0 with the PR, the same disposables got only the template's tags. A template on the defaults still gave `audiovm-dom0` and `guivm-dom0`." WITH "With the PR on bare-metal R4.3.2 dom0, disposables got only the template's tags, including both dom0 tags when the template used the defaults."

### Reader

1. Named and unnamed disposables retain the system default GUI and audio tags even when their template specifies different qubes. The linked PR updates the tags when the disposable inherits the template’s properties.

2. Users who configure a non-default GUI or audio qube on a disposable template get disposables with conflicting tags. The practical effect beyond incorrect tags is not stated.

3. QubesOS/qubes-core-admin#1014 updates the tags when cloning the template’s properties so they reflect the disposable’s actual GUI and audio qubes.

4. The extensions assign the default tags during initialization. Cloning properties bypasses the event that would normally remove those tags, so the fix updates them at that point.

5. I’d check whether the fix covers unnamed disposables, templates overriding only one of the two properties, and subsequent property changes. I’d also ask whether any existing policy relies on these tags.

6. I would have skimmed these sentences:
   - “No qube needs to start.”
   - “So does the audio extension.”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Steps run on R4.3.2, 16 Dec 2026” to see whether the tests covered unnamed disposables, since the visible reproducer creates only a named one.
