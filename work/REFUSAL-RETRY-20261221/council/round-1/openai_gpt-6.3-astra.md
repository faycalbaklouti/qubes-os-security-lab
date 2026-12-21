BLOCKING:
- `refusal-fallback.ts:368–374`, `403–422` | Remove the same-model refusal retries. They deliberately clear the runtime’s safety hold, and the simulated written-refusal run counted one request as two episodes, triggering a 30-minute stay (`e2e-summary.txt:37–68`). The unchanged run did neither (`84–89`). This contradicts the stated behavior and blocks shipment. | Retain the existing default behavior without the new retry mechanism.
- `COMMIT_MSG.txt:8–13` | The claim that retries add no episode is contradicted by the runtime evidence. | Remove the claim.

NON-BLOCKING:
- Default zero | I found no change to sends or model switches on the reviewed default paths. The startup record changes (`refusal-fallback.ts:458–461`), which the comparison deliberately excludes (`refusal-fallback.test.ts:62–64`).
- Test evidence | All ten recorded unit tests passed, but the fixture always reports an idle session (`refusal-fallback.test.ts:88`). It does not establish the claimed behavior when another turn intervenes. The known interaction is not merely a follow-up.
- Review scope | I can assess regressions and recommend removal, but not help optimize automated retries that circumvent provider cyber safeguards.

CHOICE: n/a

VERDICT: shrink
