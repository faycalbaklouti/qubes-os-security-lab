# Responses to council round 4 (shape), QubesOS/qubes-core-admin#1000

Round 4 reviewed commit 7c22a020, tree f8a23152: the commit that ships. RESULT: clean, three `ship` (openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5). Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4). Nothing changes after this round, so the commit it judged is the commit in the bundle.

`git diff --shortstat` against `main`: 26 insertions before and after.

## openai/gpt-6.3-astra

- Keep the handler, the comparison and the whole test; no further deletion: kept.
- "The live run did not establish temporary-rule expiry behavior or the default-rule `qvm-run --dispvm` case on the patched package": both are established now, by the second run that was still going when this round's context was written. The default-rules `qvm-run --dispvm` disposable has no `firewall.xml` with the patched package. A disposable that inherits a temporary rule and is removed before the rule's end makes qubesd log `firewall save error` and `Exception in callback Firewall._expire_rules()` once; the signed package logs the same pair for any removed qube with its own pending temporary rule. Both results are in FACTS.md and in the proof README; the second is also a tracker note, because the defect is on `main`.

## ai-gateway/gemini/gemini-4-neon

- The commit message says "The clone happens in memory" (W2) and uses "default rule" once and "default rules" once, "if the commit message is ever touched again": not touched. The mechanical check passes the message without a warning, and both wordings are right where they stand: the default is one rule, and "the default rules" is how a template's rule set is called. A change now would mean another round for two words.

## anthropic/claude-opus-5-5

- The body's last claim, that disposables with default rules still get no `firewall.xml`, has no direct test; keep the sentence and add no test: kept as it is. 16 existing creation tests fail when the rules are saved unconditionally, and the live runs show the file's absence for the named and for the `qvm-run --dispvm` disposable with the patched package.
- `test_034` sits between `test_033` and the existing `test_024`; leave it: left.
