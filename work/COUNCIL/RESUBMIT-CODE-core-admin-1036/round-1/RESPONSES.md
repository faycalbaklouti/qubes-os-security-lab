# Responses to council round 1 (shape), QubesOS/qubes-core-admin#1036

Round 1 reviewed commit a65a97bc, tree 39ec465f (the live PR head's tree; only the `Co-authored-by` trailer differed). RESULT: clean, all three critics `ship`. Written 14 Dec 2026 by the code author. An earlier RESPONSES.md for this round was written by ai-gateway/gemini/gemini-4-neon on the availability fallback and was withdrawn (lane dir, `gemini-internal-notes/`). The test trim and the new commit message below were written by Claude Fable 5.2 (ai-gateway-anthropic route).

The removal points are right, so I applied them, although none was blocking. A shape review asks what to delete; keeping lines all three critics would delete only because the round said `ship` would not be what I'd write. Only the test file changes: `qubes/api/internal.py` is byte-identical (blob 2035df8d) to the live PR head and to the tree of the published live proof, so the proof stands.

## openai/gpt-6.3-astra

- NB1-NB3, keep the separate loop, `any(rule.expire ...)` with `Firewall.save()`, the fixture and the test: kept.
- NB4, line 246 checks the order only on `expiring_vm`: accepted. The comment now says only what the assertion checks: "the save comes before the qube runs again". The order across qubes follows from the separate loop before the resume loop.
- NB5, resume now loads the firewall of halted local qubes; the stale pre-suspend timer handle isn't cancelled: accepted as limits for FACTS.md. The timer belongs to #999.

## anthropic/claude-opus-5-5

- NB1, `mock.Mock()` gets a truthy `expire` only implicitly: accepted, the rule now carries `expire="2099450306"`, the form the repository's tests use for a future expiry (`qubes/tests/api_admin.py:3948`).
- NB2, `features={"qrexec": True}`, both `is_running` lines and `plain_vm.get_power_state` don't serve any assertion: accepted, removed. `expiring_vm.get_power_state.return_value = "Paused"` stays because the order assertion needs `resume()`.
- NB3, the stale `call_later` handle: as GPT NB5.

## ai-gateway/gemini/gemini-4-neon

- NB1, the `features` and `is_running` setup: accepted, as Opus NB2.
- NB2, the comment overstates the single-qube assertion: accepted, as GPT NB4.

## Commit message

Rewritten in the repository's style: the `api/internal:` prefix is not one this repository uses (style checker WARN), so the subject is an unprefixed sentence; the body is in the present tense and split into short sentences. No trailer.

```
Drop expired firewall rules on resume

A timer on the event loop removes temporary (expire=) firewall rules,
and its clock stops while the system is suspended. After a resume the
net qube keeps enforcing such a rule for as long as the system slept,
at most the time the rule had left. qvm-firewall already hides it as
expired.

Save the firewall of every qube that has expiring rules before the
qubes are resumed. Saving skips expired rules, updates the net qube's
QubesDB and schedules the timer for the rules that are still valid.
```

## Result

Commit e5cb6ef3, tree dbab1ff6. Unit arms: the test fails on the base with only the test file added, passes on the commit, fails with `qubes/api/internal.py` reverted (`PR-1036/unit-arms/arms.txt`). Full CI on the commit: 1073 passed; the same 50 failing or erroring ids as on `main`; pylint 10.00/10, mypy no issues, black unchanged (`PR-1036/ci-head/`). `git diff --shortstat` against the base: 42 insertions before and after. Next: shape round 2 on this tree.
