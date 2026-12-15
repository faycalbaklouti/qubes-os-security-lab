# Responses to council round 4 (shape), QubesOS/qubes-core-admin#1032

Round 4 reviewed commit db5f38c6, tree a9842ffc: the commit that ships. RESULT: clean, three `ship` (openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5). Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4). Nothing changes after this round, so the commit it judged is the commit in the bundle.

`git diff --shortstat` against `main`: 18 insertions, 1 deletion before and after.

## openai/gpt-6.3-astra

- Keep the prefix, the test, the commit's limitation sentence and the bare issue reference; delete nothing: kept.
- The #1010 interaction stays a merge constraint: it is in FACTS.md and in the queue item's notes.

## anthropic/claude-opus-5-5

- Optionally put the tag into `test_001`'s tuple and delete `test_002`: rejected, as the critic also allows. `test_001_derived_tags_permission` is the maintainers' test for derived tags, which these are not, and an existing test changes only when the behaviour it tests is the bug.
- The PR text should say what is left behind when the restore stops (a qube without the tag and without its data): it is in FACTS.md.

## ai-gateway/gemini/gemini-4-neon

- The last sentence's second clause has a nine-word subject and the body has 11 lines against the repository's p90 of 9, "if the commit message is ever amended": not amended. The body carries two consequences a maintainer has to know before merging, and the mechanical check passes it without a warning.
