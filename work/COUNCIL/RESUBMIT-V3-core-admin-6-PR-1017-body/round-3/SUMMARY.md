# Council RESUBMIT-V3-core-admin-6-PR-1017-body, round 3 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1017-body/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This was shown on a main build in a Qubes OS 4.3.2 dom0: the policy refused" WITH "On a build of main, the policy refused"
- REPLACE "The parser ignores unknown options. Both methods now reject unknown options with ProtocolError, as vm_shutdown does." WITH "Like vm_shutdown, both methods now raise ProtocolError for unknown options instead of ignoring them."
- REPLACE "I installed qubes-core-dom0 built from main d6f47cb4 in a Qubes OS 4.3.2 dom0 under KVM, and ran it without the fix, with it, then without it again." WITH "In a Qubes OS 4.3.2 dom0 under KVM, I tested qubes-core-dom0 from main d6f47cb4 without the fix, with it, then without it again."
- REPLACE "Without the fix (run 1; run 3 was the same):" WITH "Without the fix (runs 1 and 3):"

### Reader

1. A qube allowed to query features can read a feature that policy explicitly denies by appending an unknown option to its name. The fix makes both feature lookup methods reject unknown options.

2. Users running `main` with custom policies that deny access to individual features are affected. A permitted caller can bypass those restrictions and read the denied value. No shipped policy uses such restrictions, and `release4.3` lacks the affected parser.

3. Both methods now raise `ProtocolError` for unknown options. They still accept `+deferred`, so policies must deny that form separately.

4. Rejecting unknown options closes the gap between what policy checks and what the method reads. It also follows the existing `vm_shutdown` convention.

5. I'd check that both methods reject unknown options, including extra options after `+deferred`, and that ordinary lookups and valid deferred lookups still work.

6. I skimmed the disclosure: “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see which build ran on Qubes OS 4.3.2, given that only `main` is affected, and confirm that the same policy and request demonstrated the bypass before the fix and its rejection afterward.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1017-body/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR proposes rejecting options that `CheckWithTemplate` doesn't recognize. The title classifies it as a low-priority security fix.

2. Not stated.

3. It rejects unknown `CheckWithTemplate` options.

4. Not stated.

5. What happens with unknown options today? Who can supply them, what security boundary is affected, and could rejecting them break existing callers?

6. None.

7. No. The rendered text contains only the title. There is no visible “Testing and verification” section to open.
