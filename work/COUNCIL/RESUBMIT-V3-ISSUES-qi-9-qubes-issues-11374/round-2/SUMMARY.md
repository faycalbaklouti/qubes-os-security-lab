# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374/round-2/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE "If a qube asks for a feature value and adds an unknown option, it still gets the value."
- REPLACE "accept any unknown option after the feature name. They then answer as if no option was given." WITH "silently ignore unknown options after the feature name."
- REPLACE "These calls know only one option, `+deferred`." WITH "Only `+deferred` is valid."
- REPLACE "Yet `+feature+bogus`, `+feature+deferred+x` and `+feature+` (trailing plus) all return the feature value." WITH "Even `+feature+deferred+x` and `+feature+` (trailing plus) return the feature value."
- DELETE "So a typo in an option is silently ignored instead of reported."
- REPLACE "This affects management qubes and dom0 tools that call these methods." WITH "This affects management qubes and dom0 tools using these calls."
- REPLACE "It started with commit c62902d2, which added `+deferred`." WITH "Commit c62902d2 introduced this with `+deferred`."
- REPLACE "In test-mgmt, do the plain lookup to compare against:" WITH "In test-mgmt, run a plain lookup:"
- REPLACE "The call in step 4 rejects the unknown option." WITH "Step 4 rejects the unknown option."
- REPLACE "The call in step 4 returns the same value as step 3 (`0`, then `on-vm`)." WITH "Steps 3 and 4 both return `0`, then `on-vm`."
- REPLACE "I tested only `CheckWithTemplate` live. `CheckWithTemplateAndAdminVM` uses the same parsing helper, so I think it behaves the same way." WITH "I tested only `CheckWithTemplate` live. I expect the same behavior from `CheckWithTemplateAndAdminVM` because both use the same parser."
- REPLACE "The log joins the fields of the answer with `|`." WITH "The log separates response fields with `|`."

### Reader

1. The R4.4 development version of two Admin API feature lookup calls silently accepts invalid options. The report demonstrates this on `CheckWithTemplate` and attributes the same behavior to `CheckWithTemplateAndAdminVM` because they share a parser. R4.3 is unaffected.

2. Management qubes and dom0 tools can send malformed requests and receive a successful feature lookup instead of an error. Callers have no indication that the API ignored their option.

3. The linked PR rejects unknown options with `ProtocolError("Invalid feature option")`.

4. Only `+deferred` is valid. Rejecting anything else prevents callers from mistaking an ordinary lookup for a successful request with their intended option.

5. I'd check that both calls reject unknown options, a trailing plus and extra arguments after `+deferred`. I'd also check that plain lookups and valid `+deferred` lookups still return the intended values, particularly when those values differ.

6. I skimmed these sentences:
   - “Commit c62902d2 introduced this with `+deferred`.”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section. I wouldn't open the before-fix trace on first reading because the actual behavior already gives the exact result. I'd follow the proof link before merging to check the post-fix behavior and valid lookups.
