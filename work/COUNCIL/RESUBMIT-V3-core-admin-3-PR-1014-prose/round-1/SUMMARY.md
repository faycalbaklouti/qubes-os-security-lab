# Council RESUBMIT-V3-core-admin-3-PR-1014-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md.round1: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 30 s |
| reader body.md.round1: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md.round1

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1014-prose/round-1/cut-body.md.round1` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A disposable whose disposable template uses dom0's GUI, or no GUI qube, should be outside that reach, but it carries the GUI domain's tag too when the GUI domain is the system default GUI qube, which is opt-in." WITH "If the GUI domain is the system default GUI qube (opt-in), even a disposable whose template uses dom0's GUI or no GUI qube carries its tag and falls within that reach."
- REPLACE "I reproduced it on Qubes OS 4.3.2 with one grant of the form the GUI domain setup ships: the GUI qube's `admin.vm.List` on such a disposable was answered without this change and refused with it." WITH "I reproduced this on Qubes OS 4.3.2 with one grant matching the shipped GUI policy: the GUI qube's `admin.vm.List` on such a disposable succeeded before the fix and was refused after it."
- REPLACE "A new disposable keeps the `guivm-*` or `audiovm-*` tag of the system default when its disposable template uses another GUI or audio qube, or none, so policy rules for that tag match the disposable." WITH "A new disposable keeps the default's `guivm-*` or `audiovm-*` tag even when its template uses another GUI or audio qube, or none. Policy rules for that tag still match."
- REPLACE "A new disposable copies its disposable template's properties afterwards with `clone_properties()`, which fires no `property-set` event, so the tags are never updated." WITH "The disposable then copies its template's properties with `clone_properties()`, which fires no `property-set` event, leaving the tags stale."
- REPLACE "Both extensions now handle `clone-properties` and call the function that already sets the tag." WITH "Both extensions now reuse their tag setters on `clone-properties`."
- REPLACE "The audio extension doesn't touch QubesDB at that point, as on `domain-init`, because the qube isn't running yet." WITH "As on `domain-init`, the audio extension skips QubesDB because the qube isn't running yet."

### Reader

1. A new disposable can retain the system default GUI or audio qube's policy tag after inheriting different settings from its template. That can give a compromised default GUI qube access to disposables it shouldn't manage.

2. Users who opt into a separate default GUI qube are affected even when a disposable's template uses dom0's GUI or no GUI qube. The default GUI qube could successfully call `admin.vm.List` on that disposable. The same stale tag problem affects audio, but the text doesn't demonstrate an audio policy violation.

3. Both extensions update their tags on `clone-properties` using their existing setters. The audio extension skips the QubesDB update because the disposable isn't running yet.

4. The extensions initially set the tags before the disposable inherits its template's properties. Cloning doesn't fire `property-set`, so `clone-properties` is the opportunity to bring the tags back into sync.

5. I'd check that both extensions remove the old tag when the inherited property is `None`, install the correct tag when the provider changes, and preserve legitimate access when it doesn't. I'd also check whether other callers of `clone_properties()` can operate on running qubes.

6. I would have skimmed these sentences:

   > A new disposable keeps the default's `guivm-*` or `audiovm-*` tag even when its template uses another GUI or audio qube, or none.

   > Policy rules for that tag still match.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a nested Qubes OS 4.3.2 system and in a container, with no check by hand.

7. Yes. I'd want to see how closely the test grant matches the shipped policy, whether legitimate GUI access still works, and what coverage the audio change received.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1014-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Cloning qube properties can leave the `guivm` and `audiovm` tags out of sync. The proposed fix updates both tags after cloning.

2. The tags can disagree with the cloned properties. Who is affected and what security consequence follows are not stated.

3. It synchronizes the `guivm` and `audiovm` tags after cloning properties.

4. Not stated.

5. Which tags are wrong after cloning, and what access does that grant or deny? I'd check that cloning removes stale tags, sets the correct ones, and handles inherited property values.

6. None.

7. Yes. I'd want to see the tags before and after cloning and evidence of the security impact behind `[sec:low]`.
