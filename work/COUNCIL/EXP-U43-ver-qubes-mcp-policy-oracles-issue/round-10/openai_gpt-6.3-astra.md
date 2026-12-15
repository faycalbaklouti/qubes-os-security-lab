BLOCKING: none

NON-BLOCKING:
- W9, T7: "a hit should raise the Qubes 'Denied' notice" leaves "hit" ambiguous. The table includes an existing qube for which the call succeeded. [SECURITY-WRITING.md, section 4](../inputs/prose/SECURITY-WRITING.md) calls for precise limits. | Replace "a hit should raise" with "a refused call should raise".
- S6, T2: The paragraph beginning "I tried the first in a prototype build" combines the observed result, policy constraints and test failures. [ISSUES.md, section 4](../inputs/prose/ISSUES.md) distinguishes observations from supporting detail. | Start new paragraphs at "The prototype isn't a finished fix." and "With those rules, four of the 13 tests".
- The symptom title, security grounds, documented exceptions, version, comparison table and explicit limits follow [ISSUES.md, sections 3, 4 and 7](../inputs/prose/ISSUES.md). The revised rulebook subject and AI-space qualification resolve both substantive round 9 objections. | Retain them. The [test record](../inputs/check-policy-tests.txt) supports the narrower clock-sync claim.
- The folded traces and separate proof page trade brevity for independent verification. The disclosure accounts for the sole mechanical warning. The proof URL awaits the substitution specified in [POSTING.md](../inputs/POSTING.md). | Retain the folds and disclosure. Complete the prescribed link substitution and logged-out check before posting.

CHOICE: Ask for a decision per service rather than propose the prototype for adoption. The [documented confidentiality guarantee](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md#L97-L105) and the [deliberate notification restriction](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md#L96-L98) support competing requirements. Neither source establishes which requirement the maintainer would relax.

VERDICT: ready after the non-blocking changes
