# Responses, council RCW2B-1015 round 4 (patch, commit 0c590889, tree e5f5982c)

Written by Claude Fable 5.2 on 2026-12-14. Result of the round: clean, 3 valid critiques (OpenAI, Google,
Anthropic), no blocking point. All three confirm option C. The tree is unchanged (e5f5982c). The non-blocking
points are about the commit message; three sentences are reworded, which gives commit cc29073e.
`git diff --shortstat` against `main`: +32 before the round, +32 after.

Triage (code skill C3.8): nothing to fix in code. New branch: none. Own tracker item: none new. Rejected:
another form of the issue line.

## openai/gpt-6.3-astra

- The comparison's place, the unit assertion with `load_defaults()`, the integration test with its `save()`,
  clean-up and refill wait, the `test-copy` pattern: kept, as the critic says.
- The round 3 point is resolved; keep the unit, integration and live results apart: FACTS.md and the proof
  README list them as three separate results.
- "the next request discards it and starts a normal disposable instead" overstates the fallback: **fixed.**
  `request_preload()` goes on to the next preloaded disposable and falls back only when none is current. New
  second paragraph: "Treat such a disposable as outdated. A request then discards it and takes another
  preloaded disposable or, if none is current, a normal one."
- The third paragraph's negative comparison: **reworded**, see Opus below.
- Subject, issue line, one commit, traces and limits in the PR: kept.
- Scope in the PR text (a request that already waits keeps its disposable; the restart case; expiry and
  saving of copied rules are other work; the two error pairs in the journals): all in FACTS.md. The proof
  README names the two error pairs and their cause.

## anthropic/claude-opus-5-5

- Third paragraph, one term for the thing and no agentless passive: **accepted**, with the proposed text.
  "Unlike a property change, a firewall change doesn't replace preloaded disposables right away. That
  replacement also discards disposables that are still starting or already requested."
- `Part of` or `For:` instead of the bare issue line: **not applied.** The repository guide (section 5) gives
  the bare `QubesOS/qubes-issues#N` line as the form for a related issue that the commit doesn't close, after
  Marek's own commits, and the builder's notifier treats every form except `Fixes` and `Closes` as a mention.
  The other two critics ask to keep it.
- The integration tests ran on the v4.3.53 package with one template (fedora-44-xfce); the unit test ran on
  `main` and on the `release4.3` cherry-pick: FACTS.md says so in these words.
- The qubesd restart case: it runs before the item is queued, in two arms. FACTS.md gets the result and the
  sentence that a preloaded disposable of a disposable template with custom rules is replaced once after a
  qubesd restart.
- No early return; the strings in `refresh_outdated_preload()` and the docstring; "differs with"; nothing
  unnecessary: no change, as the critic says.

## ai-gateway/gemini/gemini-4-neon

- Third paragraph, the contrast with property changes: **reworded**, see above.
- First paragraph, three times "rules" and "addresses" too narrow: **fixed.** "If the rules change
  afterwards, qubesd can still hand out that disposable, and the disposable can make connections that the new
  rules block."
- The restart check belongs to the text stage: it is run before queueing, see above.
