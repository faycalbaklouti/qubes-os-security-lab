BLOCKING:
- Remove commit 1’s same-model retry feature (`refusal-fallback.ts:7-9,22-24,47,118-135,195-201,374-380,403,412-428,466,572-575`). | It deliberately clears Senpi’s refusal hold to repeat policy-rejected requests without human intervention. The provider still checks each request, but that does not justify defeating the runtime’s stop condition. The simulated provider runs do not establish that actual refusals were false positives. | Keep the existing fallback behavior and the independent correction-run fix.

NON-BLOCKING:
- The smallest fix for the demonstrated bookkeeping bug is to exclude correction-started runs from an active episode’s outcome. Commit 2 does only that (`refusal-fallback.ts:38,178-182,527-529`). | Retain it. The supplied first-commit run fails the correction test at `refusal-fallback.test.ts:235`; the final run passes.
- `refusalFallback()` owns episode state (`refusal-fallback.ts:238-255`). `handleDecline()` records episode starts at 573, `finish()` decides stays at 355-371, and `armRetry()` owns the retry timer at 382-388. The new primary-model comparison occurs twice, at 195 and 418. | Removing commit 1 removes both new comparisons. I found no second episode counter or retry timer.
- I searched the supplied TypeScript files and patches for `sameModel`, `lastInputIndex`, `startedByCorrection`, `rungsFor`, `advance`, `armRetry`, `fireRetry` and `episodeStarts`. | `lastInputIndex()` at 163-169 selects the last input, not the first. It cannot replace the correction check. The existing `start()` fixture at `refusal-fallback.test.ts:52-127` already drives the relevant lifecycle.
- No default-zero send or switch difference was evident outside correction runs. The version and startup record change at `refusal-fallback.ts:50,464-467`. The comparison excludes that record (`refusal-fallback.test.ts:62-64`) and always reports an idle session (88). | Limit the compatibility claim to the exercised scenario. The changed-default mutant fails at the fixture’s retry-state assertion (117), before the log comparison (156).
- Neither commit includes tests. The supplied correction test checks observable switches and sends, not merely the guard. The retry-specific cases at `refusal-fallback.test.ts:160-228,244-252` belong to the removed feature. | Retain the default comparison and correction regression as evidence. The supplied real-runtime simulation reports three correction runs, one completed episode and no stay (`e2e-summary.txt:38-57`).

CHOICE: n/a

VERDICT: shrink
