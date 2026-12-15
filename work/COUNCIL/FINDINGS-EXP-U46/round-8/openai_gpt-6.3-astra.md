BLOCKING: none

NON-BLOCKING:
- Advisory, Impact: the two `unzip` calls match `run_test()` and `run_test_pr()` at `75ca7bdb`, lines 346 and 573. The opening already excludes comments with `PR_LABEL`. The new sentence resolves the missing antecedent (W7, T2). | Keep both entry points named. [DOCS.md, §7](../inputs/prose/DOCS.md#7-accuracy-and-tone)
- Audit notes, openQA trigger API: lines 440–469 and 511–527 support the four parameter checks, HTTP 400 for a malformed label, HTTP 404 without a configured trigger and the 14 permitted variables on `main`. The wording distinguishes requesting a pipeline from successfully starting one (W4, T7). | Keep the revised paragraph.
- Classification and placement: the advisory limits `sec:low` to the demonstrated infrastructure impact. The two builder observations remain hardening notes, and the refuted lead remains visible. | Keep folder `02` and the separate audit page. [SECURITY-WRITING.md, §§2–5](../inputs/prose/SECURITY-WRITING.md#2-attacker-what-they-control-and-the-boundary)
- Evidence and layout: the five proof pages distinguish earlier runs, the stand-in service, validator tests and the two builder checks. Linking the existing fix proof avoids duplicating its logs. The short tables and lists preserve the distinctions without requiring wide tables or additional folds. | Keep the split, the stated testing limits and the existing index exclusions. [DOCS.md, §§1–3](../inputs/prose/DOCS.md#1-where-a-change-goes) and [BRIEF-EXCERPT.md](../inputs/BRIEF-EXCERPT.md)
- All seven files match the reviewed patch. Every relative Markdown link resolves, and neither edit changes a link. The style checker exited 0 on all seven pages. Its S6 warnings concern the required model credits; the remaining lead warning names `qb list-deps`, the command readers need to identify (W1). Neither edit introduces a D0 objection. | Retain the disclosures and command name.

CHOICE: Option (c), linking the published proof without copying it. This keeps the tested fix and its evidence together while preserving the earlier runs separately. [DOCS.md, §1](../inputs/prose/DOCS.md#1-where-a-change-goes)

VERDICT: ready
