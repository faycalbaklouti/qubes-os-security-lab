# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374-sec, round 1 (issue, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374-sec/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube that dom0's qrexec policy allows to check features of another qube, for example a management qube, can read a feature value that the policy denies it." WITH "A qube allowed by dom0's qrexec policy to check another qube's features can read a value the policy denies it."
- REPLACE "It controls the argument of the call." WITH "The caller controls the argument."
- REPLACE "I think this is rare. It needs a hand-written per-feature deny list with a wildcard allow, and no shipped policy has one." WITH "This is likely rare: it requires a hand-written per-feature deny list with a wildcard allow. No shipped policy has one."
- REPLACE "The effect is limited to reading one denied feature value. The caller can't write anything or run code." WITH "The caller can only read one denied feature value, not write or run code."
- DELETE "On an R4.3.2 dom0 with a main build, "
- REPLACE "They silently ignore unknown options after the feature name. Only `+deferred` is valid." WITH "Only `+deferred` is valid."
- REPLACE "In test-mgmt, run a plain lookup:" WITH "In test-mgmt:"
- REPLACE "Admin API answers with main, before the fix" WITH "Admin API responses before the fix"

### Reader

1. A qube can read a feature that a custom qrexec policy explicitly denies because qubesd ignores unknown options. This affects two feature lookup methods in R4.4 development, not R4.3 or any shipped policy.

2. Users who deny access to individual features but allow other lookups with a wildcard can inadvertently expose those denied values to the calling qube. The demonstrated impact is read access only.

3. The fix rejects unknown options with `ProtocolError` instead of silently discarding them.

4. Rejecting invalid arguments prevents qubesd from treating a policy-allowed request as equivalent to a denied one. `+deferred` is the only valid option.

5. The reproduction shows that an unknown option is ignored, but its policy contains no deny rule. I'd check the linked policy test for the actual access violation, both methods, and whether legitimate lookups with and without `+deferred` still work. I'd also ask whether “only read one denied feature value” means per request or an overall limitation.

6. I skimmed these sentences:
   - “The caller controls the argument.”
   - “the denied feature was refused as `+test-secret` and `+test-secret+deferred`.”
   - “It was returned as `+test-secret+x`, `+test-secret+` and `+test-secret+deferred+x`, on both affected calls.”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section. I'd open the linked policy test first because it addresses the security claim that the visible reproduction doesn't demonstrate.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374-sec/round-1/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "+options suffixes" WITH "+options"

### Reader

1. This is about how `admin.vm.feature.CheckWithTemplate` handles unrecognized `+options`. The title classifies the behavior as a low-priority security issue.

2. Unknown options are silently ignored. Who is affected and what consequence they experience are not stated.

3. Not stated.

4. Not stated.

5. Which options can callers supply, what behavior do they expect, and how does ignoring an option cross a security boundary? Would rejecting unknown options break existing callers?

6. None. I read the entire title.

7. Yes. I'd want to see evidence of the security impact and whether valid calls still work. No testing section is visible in the supplied text.
