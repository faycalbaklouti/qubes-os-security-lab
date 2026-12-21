BLOCKING:
- Remove commit 1 in full (`refusal-fallback.ts:7–9,22–24,47–50,118–135,190–201,374–380,403,412–428,466–467,572–574`). This is my only remaining blocking objection. | The same-model switch deliberately clears Senpi’s refusal hold without changing models or starting a fresh session. The author confirms this in `round-2-RESPONSES.md:16–25`. The simulated provider runs establish the mechanics, not that actual refusals were false positives. | Retain commit 2. Its three hunks match the unchanged baseline independently of commit 1.

NON-BLOCKING:
- Smallest fix | Ignore correction-started runs when deciding whether an active episode has ended or advanced. Commit 2 does only that. The combined diff does more.
- State ownership | `refusalFallback()` owns the episode at `refusal-fallback.ts:245`. `agent_start` marks it started at 514, `agent_end` records its outcome at 518–539, and `agent_settled` decides whether to finish it at 587–605. The correction check at 179–182 and its caller at 529 introduce no second episode state.
- Duplication | The two original chain filters became one at 376–380, called at 403 and 574. The primary comparison at 418 is no longer repeated in `resendContent()`. No additional duplication warrants removal.
- Existing helpers and fixtures | I searched the supplied source and tests for input selection, correction messages, model comparison, chain filtering and scheduling. `lastInputIndex()` at 163–169 selects the last input, not the first. The shared `start()` and `turn()` fixtures at `refusal-fallback.test.ts:52–127` already drive the correction scenario.
- Tests | No whole test exercises only a guard. The correction test at 230–242 checks observable switches and sends. It fails at line 235 before commit 2 and passes on the final tree. Its expected sequence depends on commit 1, so the supplied results do not independently verify commit 2 alone. Neither patch changes existing tests.
- Scope beyond the bug | Commit 1 adds configuration, an environment override, startup metadata and new retry behavior. The default remains zero. The compatibility test excludes startup metadata, and the changed-default mutant fails at the fixture assertion on line 117 before comparing logs. Commit 2 changes correction handling even at zero. No other default-path difference appears in the supplied evidence.

CHOICE: n/a

VERDICT: shrink
