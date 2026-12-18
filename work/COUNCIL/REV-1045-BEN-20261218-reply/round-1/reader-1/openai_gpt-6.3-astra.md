1. The proposed fix makes disposable cleanup wait for startup to finish. The author confirms the delay Ben raised, gives measured timings, and asks whether to replace this PR with a fuller backport.

2. The original bug and whom it affects are not stated. With this PR, cleanup during startup can take 5.5 to 7 seconds, or about 14 seconds if the disposable's net qube also needs to start.

3. `cleanup()` waits for the disposable to finish starting before removing it.

4. Not stated. The reply acknowledges the downside and offers an alternative.

5. Does the full backport from #867 avoid waiting for startup while still ensuring cleanup succeeds if startup fails or stalls? What additional behavior would it change on release4.3?

6. “Written with AI assistance (test timings and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There is no “Testing and verification” section in this reply. I'd open the linked logs if I needed to check how the wait was measured. The quoted timings are enough to understand the trade-off.
