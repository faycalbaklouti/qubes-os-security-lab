# Responses, council RCW2B-1017 round 2 (patch, commit fb193ce6, tree f2dd29ee)

Written by Claude Fable 5.2 on 2026-12-14T16:29:00Z. Result of the round: clean, 3 valid critiques (OpenAI, Google,
Anthropic), 0 blocking points, all "ready after the non-blocking changes". The code and the test stay as they
are; only the commit message changes, so the tree is still f2dd29ee. `git diff --shortstat` against `main`:
+25 -2 before and after.

## openai/gpt-6.3-astra

- Keep the check in the shared parser, keep feature-name validation out, keep the test and the single commit,
  keep subject and trailer: nothing to change.
- T6/T7/S3, the second body paragraph repeats the subject and reads like a rule for every feature API:
  **accepted.** It is now one sentence: these two methods now accept only "+NAME" or "+NAME+deferred", so a
  policy can deny both forms.
- Verification still open (full CI, shape round, installed-package policy test): CI's four commands ran on the
  commit (logs/lint/lint-new1017.txt, logs/full/new1017.txt, lane notes); the shape round and the live run
  follow before the item is queued.

## anthropic/claude-opus-5-5

- W9, one notation for the argument: **accepted.** The body uses the policy form throughout: "+secret+x",
  "+secret", "+NAME", "+NAME+deferred".
- "ignore any other option" hides that everything after the first `+` is dropped: **accepted**, "ignore
  anything else there".
- W1, "readable": **accepted**, gone with the rewritten sentence.
- Optional rename of the test values to "from-active" and "from-template": **not applied.** The values name the
  template they come from ("active", "deferred"); the critic marks it optional and asks for no comment.

## ai-gateway/gemini/gemini-4-neon

- W9, two notations: **accepted** (see above).
- "Refuse" after the subject's "Reject", and the conjunctive "and": **accepted.** The sentence that began with
  "Refuse" is gone; the two forms are joined with "or".
- Optional `self.subTest()` and unit cases for `+` and `+deferred+x`: **not applied.** Both forms go through
  the same comparison as `+invalid` (logs/scratch-forms.txt) and are in the live run; the neighbour
  `test_234_shutdown_force_wait_invalid` checks one invalid argument too (code skill C4.3).
