1. This PR makes disposable cleanup wait for startup to finish, which can take 18 seconds if the net qube also needs to start. The alternative in #867 is faster, but its R4.3 backport can deadlock. The author asks whether to fix and backport #867 or merge this PR for now.

2. With the #867 backport, users running `qvm-run --dispvm` get no reply if the disposable's domain is destroyed externally during startup. The disposable remains until qubesd restarts. Stock 4.3.55 handles that case correctly. The original bug this PR fixes is not stated.

3. This PR makes `cleanup()` wait for startup to finish. The alternative cancels startup instead.

4. Waiting avoids the deadlock observed with the backport, at the cost of slower cleanup. The domain-stopped handler holds a lock while waiting for the cancelled startup, whose cleanup needs that same lock.

5. I'd check whether main reproduces the deadlock, whether the cancellation can happen outside the lock, and what happens with this PR if startup stalls. I'd also want the actual proof link in place of `PROOF_URL`.

6. I would have skimmed:
   - “I backported your four commits from #867 to release4.3 offline, plus "Clean return logic on transport success or failure" from #751, which they need there.”
   - “The rest is on PROOF_URL.”
   - “Written with AI assistance (backport, tests and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There is no “Testing and verification” section in this reply. I'd open the proof link to check the deadlock trace and the results with `cancel_start()` removed before deciding which approach to take.
