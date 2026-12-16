# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 21 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 42 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If a disposable template's GUI qube or audio qube is not the system default, a disposable created from it gets two extra tags, `guivm-<default>` and `audiovm-<default>`. It also gets the tags for its own GUI qube and audio qube. This happens for named and unnamed disposables." WITH "If a disposable template uses a non-default GUI or audio qube, named and unnamed disposables get `guivm-<default>` and `audiovm-<default>` in addition to their own GUI and audio tags."
- REPLACE "In the steps the defaults are guivm and audiovm = dom0 (`qubes-prefs default_guivm`, `qubes-prefs default_audiovm`)." WITH "Both defaults are dom0 (`qubes-prefs default_guivm`, `qubes-prefs default_audiovm`)."
- REPLACE "`test-disp` has `guivm-gui-test` and `audiovm-gui-test`, and no `guivm-dom0` or `audiovm-dom0`." WITH "`test-disp` has `guivm-gui-test` and `audiovm-gui-test` but neither dom0 tag."
- REPLACE "`test-disp` also has `guivm-dom0` and `audiovm-dom0`, even though its `guivm` and `audiovm` are both `gui-test`." WITH "`test-disp` also has `guivm-dom0` and `audiovm-dom0` despite both settings being `gui-test`."
- REPLACE "When the disposable is initialized, its `guivm` is still the default, so the GUI extension adds the tag for the default" WITH "At initialization, the GUI extension tags the disposable with its still-default `guivm`"
- REPLACE "After that the template's properties are copied. The copy doesn't fire the property-set event that would remove the old tag." WITH "Copying the template's properties afterwards doesn't fire the property-set event that would remove the old tag."
- DELETE "I tested it on a bare-metal R4.3.2 dom0."
- REPLACE "Steps run on R4.3.2, 16 Dec 2026" WITH "R4.3.2 dom0, bare metal, 16 Dec 2026"

### Reader

1. Disposables can end up with two sets of GUI and audio tags: the system defaults and the ones inherited from their template. The linked fix updates the tags when the disposable inherits those properties.

2. Users whose disposable templates specify a non-default GUI or audio qube get stale default tags on both named and unnamed disposables. The report doesn't say what practical effect those extra tags have.

3. QubesOS/qubes-core-admin#1014 updates the tags when the template's properties are cloned, removing the stale default tags.

4. The extensions assign tags before the disposable inherits its template's settings. Cloning bypasses the property-set event that would normally remove the old tags.

5. I'd check both named and unnamed disposables, including cases where only one of the two properties differs from the default. I'd also ask whether any existing policy relies on these tags and whether already-created disposables need correction.

6. “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “R4.3.2 dom0, bare metal, 16 Dec 2026” to check the unnamed disposable result, since the visible reproducer creates only a named disposable.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Disposables get unexpected tags associated with the default GUI and audio qube. The title reports this as a bug but doesn't explain what the tags affect.

2. Disposables receive extra tags. Which users or configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. Which tags are added, which should be present, and do the extra tags affect policy decisions? Does this happen when the GUI and audio qubes are set explicitly too?

6. None.

7. No. Only the title is visible, and there's no “Testing and verification” section to open.
