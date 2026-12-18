# Council REV-1045-BEN-20261218-reply, round 3 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.v4.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 27 s |
| reader reply.v4.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.v4.md

Cut text: `/srv/lanes/council/REV-1045-BEN-20261218-reply/round-3/cut-reply.v4.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "while the preload was starting" WITH "during preload startup"
- REPLACE "and the disposable is left behind, still listed after a qubesd restart" WITH "and the disposable remains listed after a qubesd restart"
- REPLACE "The domain-stopped handler waits for the cancelled start while holding the lock the start's cleanup needs." WITH "The domain-stopped handler holds the lock needed for cleanup while waiting for the cancelled start."
- REPLACE "The rest is on PROOF_URL." WITH "Details: PROOF_URL."

### Reader

1. This is a choice between making disposable cleanup wait for startup to finish and backporting the faster cancellation approach from #867 to R4.3. The backport introduces a hang when the domain is destroyed during startup. The author asks which approach Ben and Marek prefer.

2. On 4.3.55, the original problem this PR addresses is not stated. With the proposed backport, someone running `qvm-run --dispvm` gets no answer if the domain is destroyed externally during startup. The disposable remains listed even after restarting qubesd.

3. This PR makes `cleanup()` wait for startup to finish. The measured wait was 5.5 to 9 seconds during preload startup and 14 to 18 seconds when the net qube also had to start. The alternative backport handled the same drops in under a second.

4. Waiting avoids the cancellation hang observed with the backport, at the cost of slower cleanup. Why the original behavior needs changing is not stated.

5. I'd check that this PR handles external domain destruction correctly, whether the cancellation hang also occurs on main, and whether the longer cleanup delay is acceptable for R4.3. I'd also want the missing proof link.

6. “I backported your four commits from #867 to release4.3 offline, plus "Clean return logic on transport success or failure" from #751, which they need there.”

   “Written with AI assistance (backport, tests and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There is no “Testing and verification” section in the rendered reply. I'd open the proof of the hang because it determines which approach I'd prefer, but `PROOF_URL` is still a placeholder.
