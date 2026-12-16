# Council RESUBMIT-V3-core-admin-6-PR-1017-body, round 2 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 17 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1017-body/round-2/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This was shown on a main build in a Qubes OS 4.3.2 dom0: the policy refused" WITH "The policy refused"
- REPLACE "The parser treats any other text there as if no option was given." WITH "The parser ignores unknown options."
- REPLACE "Only main is affected, since the parser came with c62902d2 and release4.3 doesn't have it." WITH "Only main is affected: release4.3 lacks the parser introduced in c62902d2."
- REPLACE "in a Qubes OS 4.3.2 dom0 running as a KVM guest" WITH "in a Qubes OS 4.3.2 dom0 under KVM"

### Reader

1. A qube can read a feature that dom0 policy explicitly denies by appending an unknown option to the request. The fix makes both feature lookup methods reject unknown options instead of silently ignoring them.

2. Users running `main` with custom policies that allow either method but deny access to specific features can have those features disclosed to an untrusted qube. No shipped policy uses such restrictions, and `release4.3` is unaffected.

3. Both methods now raise `ProtocolError` for unknown options. The valid `+deferred` option remains available, so policies must still deny both valid forms.

4. Rejecting unknown options prevents the parser from treating a differently spelled request as the denied feature lookup. It also follows the existing `vm_shutdown` convention.

5. I'd check that both methods reject unknown options, including when combined with `+deferred`, and that both valid forms still work. I'd also check which revision was installed for the Qubes OS 4.3.2 test, since the affected parser exists only on `main`.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see the policy denial and the successful read before the fix, the rejection afterward, and confirmation that the live test ran the affected code.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1017-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The PR proposes rejecting unrecognized options in `CheckWithTemplate`. It labels the change as a low-priority security fix.

2. Not stated.

3. It rejects unknown `CheckWithTemplate` options.

4. Not stated.

5. Which options are currently accepted, who controls them, and what security boundary does that affect? Could rejecting them break existing callers?

6. None.

7. Yes. I'd want to see the current behavior, the security impact, and whether valid options still work. No “Testing and verification” section is visible.
