# Council RESUBMIT-V3-core-admin-3-issue-11371, round 2 (issue, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 43 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-issue-11371/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised GUI qube can read the class, state and UUID of a disposable whose template uses dom0's GUI, if it is the system default GUI qube (opt-in)." WITH "A compromised system default GUI qube (opt-in) can read the class, state and UUID of a disposable whose template uses dom0's GUI."
- REPLACE "rule that the GUI domain setup ships" WITH "rule shipped with the GUI domain setup"
- REPLACE "Shown on Qubes OS 4.3.2 with an ordinary qube in that role and that one rule." WITH "Tested on R4.3.2 with an ordinary qube in that role and only that rule."
- REPLACE "The cause: named and unnamed disposables" WITH "Named and unnamed disposables"
- REPLACE "To reproduce the extra tags alone: both defaults are dom0" WITH "For the tag test alone, both defaults are dom0"
- REPLACE "For both GUI and audio, cloning the template's properties skips the property-set event that removes the old tag." WITH "Cloning the GUI and audio properties skips the property-set event that removes the old tag."
- REPLACE "The policy test made `gui-test` the system default GUI qube, set the disposable template to dom0's GUI and audio, and added the shipped rule for that qube." WITH "The policy test used an ordinary qube as the system GUI default, added its shipped rule and set the template's GUI and audio to dom0."
- REPLACE "The test ran with packages built from `main` without and with the PR on a Qubes OS 4.3.2 dom0. With the PR the call was refused." WITH "On R4.3.2 dom0, the test used packages built from `main` with and without the PR. With the PR, the call was refused."

### Reader

1. Disposables can retain the system default GUI and audio tags even when their template assigns different qubes. The stale GUI tag lets the system default GUI qube read metadata about a disposable it doesn't manage.

2. Users who opt into a separate default GUI qube and use disposable templates that override it are affected. If compromised, that GUI qube can read the disposable's class, state and UUID through `admin.vm.List` under the shipped policy. The issue demonstrates stale audio tags too, but no audio-related information disclosure.

3. QubesOS/qubes-core-admin#1014 updates the tags when the GUI and audio properties are cloned, leaving only the tags for the assigned qubes.

4. Cloning skips the property-set event that normally removes the old tag. Updating the tags during cloning addresses the cause and keeps the existing policy usable.

5. I'd check that named and unnamed disposables both get the correct tags, that overriding just one property works, and that the assigned GUI qube retains its intended access. I'd also check whether any shipped audio policy grants access through the stale audio tag.

6. I would have skimmed these sentences:

   > Tested on R4.3.2 with an ordinary qube in that role and only that rule.

   > On R4.3.2 dom0, the test used packages built from `main` with and without the PR.

   > Written with AI assistance: AI models found the bug, ran the steps and the policy test on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. Yes. The fold is called “Runs on R4.3.2,” rather than “Testing and verification.” I'd open it because the numbered steps demonstrate the stale tags with dom0 as the default, whereas the security claim relies on the reverse configuration. I'd want to see the successful metadata query before the fix and its refusal afterward.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-issue-11371/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Disposable qubes inherit tags from the default GUI and audio qubes. Policy rules can match those tags on the disposables.

2. A disposable can match a policy rule intended for another qube. Which users are affected and what access this grants are not stated.

3. Not stated.

4. Not stated.

5. Which tags are inherited? Can you show a policy rule that grants a disposable unintended access? Would the fix preserve legitimate policy matches?

6. None. I read the entire title.

7. Yes. I'd look for a policy decision that demonstrates the security impact before the fix and the expected decision afterward. No such section is visible here.
