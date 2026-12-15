# Responses, council RCW2B-1015 round 3 (patch, commit 5b05328b, tree e5f5982c)

Written by Claude Fable 5.2 on 2026-12-14. Two critics answered and both block on the same point: Claude
Opus 5.5 and Gemini 4 Neon. GPT 6.3 Astra returned one opening line without the sections, which counts as not
done. The tool then asked Gemini 4 Carbon; its answer is at the end of this file. Both valid critics confirm
option C, the comparison without a handler.

The answer to the round: the tree is unchanged (e5f5982c). Only the commit message is reworded, which gives
commit 0c590889. `git diff --shortstat` against `main`: +32 before the round, +32 after.

Triage (code skill C3.8): fixed in the code that owns the state: no code had to change. New branch: none. Own
tracker item: the refresh path that discards starting and requested disposables (TRACKER-NOTES.md, note 4).
Rejected: the preposition in the test's docstring.

## anthropic/claude-opus-5-5

- BLOCKING, `test_022_preload_discard_outdated_firewall` never ran: **done, in three arms**, in dom0 of the
  test system with a user session (the first try had none, which is why `setUp` failed there).
  - `logs/integ-01-tests-only.log`, stock runtime with the new test: `test_021` passes, `test_022` fails with
    `AssertionError: 'disp4368' unexpectedly found in ['disp4368']`. The request got the preloaded disposable.
  - `logs/integ-02-with-commit.log`, with the commit: both pass.
  - `logs/integ-03-tests-only-again.log`, stock runtime again: `test_022` fails the same way
    (`'disp8593' unexpectedly found in ['disp8593']`).
  The test stays in the commit.
- A request that already waits for a starting disposable keeps it (case L2): it is the one visible limitation
  in FACTS.md, as proposed.
- The per-case journal claim rested on an 8 s window: **accepted.** The proof README and FACTS.md no longer say
  "no error". They say that runs 1 and 2 have the same two "Start failed" and "never retrieved" pairs at the
  same points, and that the script caused them: it sets `preload-dispvm-max` to 0 between cases while a
  disposable is still starting. What L1 does show: the starting disposable wasn't discarded when the rules
  changed, it became ready 36 s later, and the next request discarded it.
- Behaviour after a qubesd restart: **accepted, as a live case in two arms.** It runs after the other PR's
  run on the same test system (`e2e/restart-1015.sh`); the result goes into the proof and FACTS.md. Until
  then FACTS.md lists it as not run.
- Leaving out the handler, and the question for the maintainers: FACTS.md carries the question for the PR
  text. The stall of the refresh path is TRACKER-NOTES.md, note 4.
- Commit body, "so it can reach": **fixed.** "…so the disposable can reach addresses that the new rules
  block."
- Commit body, the cost for the next request: **fixed.** "…so that the next request discards it and starts a
  normal disposable instead."
- The two `test-copy` warnings of the shape check: the integration tests for outdated preloaded disposables
  have one copy of their set-up lines per reason (`test_019` to `test_021`); a shared helper would mean
  rewriting those three tests. Recorded in DECISION.md and the lane note.
- The third live arm: finished. `logs/live-03-stock-again.log` gives the result of the first arm: in case 3
  the request ran in the waiting disposable and 3 of 3 pings were answered.

## ai-gateway/gemini/gemini-4-neon

- BLOCKING, the integration test was not executed: **done**, see above.
- The commit message doesn't say why there is no handler: **accepted.** Third paragraph: "Waiting disposables
  aren't refreshed when the rules change, as they are when a property changes. That refresh also discards
  disposables that are still starting or already requested."
- Sentence 2, the pronoun and the vague target: **fixed**, see above.
- Paragraph 2 repeated both noun phrases and part of the subject: **tightened.** "Treat such a disposable as
  outdated, so that the next request discards it and starts a normal disposable instead."
- The third live arm: finished, see above.
- The preposition in the test's docstring ("differs with"): **not changed.** The line copies its two
  neighbours word for word except the noun (`test_020`: "differs with disposable template", `test_021`:
  "differ with the disposable template"). The three arms ran this exact file; one changed word would need a
  new package and three more runs without any change in behaviour.

## openai/gpt-6.3-astra

No critique. The answer was one opening line ("I read this as a council review ...") without the sections the
prompt asks for.

## ai-gateway/gemini/gemini-4-carbon

Pending when this file was first written: the tool was still waiting for a critic slot. See the end of the
file once its answer is in.
