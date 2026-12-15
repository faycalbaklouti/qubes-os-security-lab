# Responses to council round 3 (shape), QubesOS/qubes-core-admin#1000

Round 3 reviewed commit 1a93b256, tree f8a23152. RESULT: clean, three `ship` (openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5). Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4).

The tree has not changed since: f8a23152. The commit message has: the one this round read was written by Claude Opus 5.5 during a fallback, and the rule is that Fable writes what is submitted. So the message is written again (round-2 RESPONSES.md has it) and one more shape round runs on the final `git format-patch` output, commit 7c22a020.

`git diff --shortstat` against `main`: 26 insertions before and after.

## openai/gpt-6.3-astra

- Keep the handler, the comparison, the reused `Firewall` methods and fixture, and the test; delete nothing: kept.
- "The live package result was unavailable at review time": it is now. Run 1, three arms: after a qubesd restart the named and the `qvm-run --dispvm` disposable list `accept` on the signed 4.3.55-1 and `drop` with this commit; the firewall qube's QubesDB has `0000 = action=accept` against `action=drop`; the probe gets 3 replies against 0; signed 4.3.55-1 again gives `accept` and 3 replies.

## ai-gateway/gemini/gemini-4-neon

- No blocking and no non-blocking point. Its note that an inherited `expire=` rule now arms the timer is the same point as below.

## anthropic/claude-opus-5-5

- Shorten the handler docstring to one line (optional): rejected. Its second half says why the save is needed (the rules exist only in memory) and when it is skipped, which the body alone doesn't. `qubes/vm/dispvm.py` also stays identical to the file in the tested package.
- `save()` now arms an expiry timer for inherited temporary rules on a disposable that may be removed first: no code change, as the critic says. The live check planned for it was void in run 1 (the script restarted qubesd before the rule's end) and is repeated without a restart in the second run; the stock and patched results go into FACTS.md before anything is called pre-existing.
