# Council RESUBMIT-V3-core-admin-6-PR-1017-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1017-body/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "can read a feature that a deny rule for "+NAME" withholds from it. It only has to ask for "+NAME+x" instead." WITH "can bypass a deny rule for "+NAME" and read the feature by asking for "+NAME+x"."
- REPLACE "This was shown on a main build in a Qubes OS 4.3.2 dom0: the policy refused" WITH "On main, the policy refused"
- DELETE "With this change, that call ends with ProtocolError."
- REPLACE "The option parser ignores any other text in that place and looks the feature up as if no option was given." WITH "The parser treats any other text there as if no option was given."
- REPLACE "Now any option other than "deferred" ends the call with ProtocolError, as vm_shutdown already does for its options." WITH "Both methods now reject unknown options with ProtocolError, as vm_shutdown does."
- REPLACE "A policy that denies a feature still has to name both "+NAME" and "+NAME+deferred", because the deferred option works as designed." WITH "Policies must still deny both "+NAME" and "+NAME+deferred"
- REPLACE "I ran it three times: without the fix, with it, and without it again." WITH "I ran it without the fix, with it, then without it again."
- REPLACE "The new test fails without the fix and passes with it, also when merged into today's main." WITH "The new test fails without the fix and passes with it, including on today's main."

### Reader

1. A qube can read a feature that dom0 policy explicitly denies by appending an invalid option to the request. The PR makes both feature lookup methods reject unknown options.

2. On `main`, a qube allowed to call either method can bypass a custom deny rule for a specific feature. No shipped policy uses such a rule, and `release4.3` lacks the affected parser.

3. Both methods return `ProtocolError` for unknown options. They still accept `+deferred`, so policies must deny both valid forms to block access to a feature.

4. The parser currently ignores unknown options, letting different policy arguments resolve to the same feature. Rejecting them follows the existing `vm_shutdown` convention.

5. I'd check that both methods reject malformed arguments and still handle ordinary and deferred lookups correctly. I'd also check which revision ran on Qubes OS 4.3.2, since the release branch is unaffected. The policy guidance needs a closing quote and a period after `+NAME+deferred`.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see how the test exercised the affected `main` code on a 4.3.2 system and whether it covered both methods and the valid `+deferred` option.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1017-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR changes how `CheckWithTemplate` handles options it doesn't recognize. The author considers it a low-priority security fix.

2. Not stated.

3. It rejects unknown `CheckWithTemplate` options.

4. Not stated.

5. What happens to unknown options today? Who can supply them, and what security boundary does that affect? Could rejecting them break existing callers?

6. None.

7. Yes. I'd want to see the security impact before the fix and confirm that recognized options still work. The supplied text contains only the title, so there's no testing section to open.
