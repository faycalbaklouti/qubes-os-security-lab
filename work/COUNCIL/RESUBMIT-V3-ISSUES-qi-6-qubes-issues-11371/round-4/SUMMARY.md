# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371/round-4/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If a disposable template uses a non-default GUI or audio qube, named and unnamed disposables get both the template's tags and the corresponding system default tags." WITH "Named and unnamed disposables get both the template's and the system's tags when the template overrides the GUI or audio default."
- REPLACE "At initialization, the GUI extension tags the disposable with its still-default `guivm`" WITH "The GUI extension initially tags the disposable with the default `guivm`"
- REPLACE "Copying the template's properties skips the property-set event that removes the old tag. So does the audio extension." WITH "For both GUI and audio, cloning the template's properties skips the property-set event that removes the old tag."
- REPLACE "including both dom0 tags when the template used the defaults." WITH "including both dom0 tags for a template using the defaults."
- DELETE "Full log: PROOF_URL"

### Reader

1. Disposables inherit the correct GUI and audio qubes from their template but retain tags for the system defaults. The linked PR corrects the tags during creation.

2. Users whose disposable template overrides the default GUI or audio qube get conflicting tags on both named and unnamed disposables. The text doesn't say what happens to users as a result of those extra tags.

3. QubesOS/qubes-core-admin#1014 updates the GUI and audio tags when the disposable inherits the template's properties.

4. Cloning properties skips the property-set event that normally removes the old tag, so the tags need updating during cloning.

5. I'd check whether the fix covers unnamed disposables and templates that override only one of the two properties. I'd also ask whether any policy relies on the stale tags.

6. “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Steps run on R4.3.2, 16 Dec 2026” to check the unnamed disposable case, since the visible reproducer creates only a named disposable.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Disposables receive extra tags associated with the default GUI and audio qube. The title reports this as a medium-priority bug.

2. Disposables get unexpected tags. The effect on users is not stated.

3. Not stated.

4. Not stated.

5. Which tags appear, which should be present, and do the extra tags affect policy decisions? I’d also check that a fix preserves legitimate tags when a disposable uses a non-default GUI or audio qube.

6. None. I read the entire title.

7. Yes, if available. I’d want to see the actual and expected tag lists for the same disposable. No testing section is visible in the supplied text.
