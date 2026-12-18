# Council REV-1045-BEN-20261218-reply, round 2 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.v3.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 38 s |
| reader reply.v3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.v3.md

Cut text: `/srv/lanes/council/REV-1045-BEN-20261218-reply/round-2/cut-reply.v3.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, with this PR `cleanup()` waits for the whole start. That took" WITH "Yes, with this PR `cleanup()` waits for startup to finish:"
- REPLACE "With the set from #867, the same drops took under a second." WITH "With #867, the same drops took under a second."
- REPLACE "I backported that set to release4.3 offline. It has your four commits from #867, plus" WITH "I backported your four commits from #867 to release4.3 offline, plus"
- REPLACE "One case hangs. If a disposable's domain is destroyed from outside while it starts," WITH "The backport hangs if a disposable's domain is destroyed from outside during startup:"
- REPLACE "The cause is the domain-stopped handler. It waits for the cancelled start while it holds its lock, and the start's cleanup needs that lock." WITH "The domain-stopped handler waits for the cancelled start while holding the lock the start's cleanup needs."
- REPLACE "A test build without that handler's `cancel_start()` behaves like 4.3.55 in that case." WITH "A test build without that handler's `cancel_start()` behaves like 4.3.55 here."
- REPLACE "The release4.3-only wait from #1005 isn't the cause, because a build without it hangs too, through code main also has." WITH "The release4.3-only wait from #1005 isn't the cause: a build without it still hangs in code shared with main."
- REPLACE "So I think main hangs as well, but I haven't run main." WITH "I suspect main hangs too, but I haven't run it."
- REPLACE "I'll prepare either one, and close this PR if you pick the set." WITH "I'll prepare either and close this PR if you pick the set."

### Reader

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
