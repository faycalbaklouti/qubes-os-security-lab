# PLAN: rework of QubesOS/qubes-core-admin#1041 to the 15 Dec standards

Problem: #1041 ("Set active_template before template changes [bug:low]") records the template in use in a `property-pre-set:template` handler, so the Whonix and Kicksecure extensions no longer retag a running qube before it runs its new template. ben-grande objected to writing in `pre-set` (inline 4933002020). We agreed in public, proposed that the extensions defer their tag update, and asked whether to close the PR. ArrayBolt3 (Whonix) found that acceptable, and nobody has answered the close question. The user noted on the PR that the body still has a "Security grounds" paragraph although the tag is `[bug:low]`. D4.9 says a kind change edits the body too.

## Options for the code and commits

A. Keep the code and the single commit, and replace the body (`pr-keep`). Nothing is force-pushed while the maintainer decides between closing the PR and keeping it. Cost: the PR keeps test and fix in one commit, against the 15 Dec "tests in their own commit" rule, until a revision happens.
B. Split into a fix commit and a test commit on the same tree, plus the new body (`pr-revision`). This meets the commit rule. Cost: the force-push re-presents the design the reviewer disliked, without addressing his inline point. C6.3 says "implement theirs or withdraw", and a split does neither. If the PR survives, the code changes and the split is redone.
C. Rewrite the core-admin change to avoid the `pre-set` write. None of the core-admin alternatives REV-1041-BEN considered does: post events run extension handlers on `LocalVM` before AppVM's own handler, a temporary attribute in `pre-set` is still a write there, and recovering the template from storage was called "messy" by marmarek (#870 r4243553793). We proposed deferring the tag update in the extensions instead, which are other repositories and outside this lane.
D. Withdraw (close) the PR ourselves. We asked the maintainer, and the user left closing to the maintainers ("feel free to close too"). Closing before an answer pre-empts both.

Maintainers' preference, with evidence: ben's review and inline comment (design objection, no request to restructure commits), C6.3 of the code guide, and the guide's section 7 ("keep a maintainer's commit as is ... tests that pass on main in one commit, the fix with its tests in the next", #1006). This points to A: don't push code under a pending design question.

## Options for the body

1. Regenerate the body with prose_writer.py from FACTS.md. What breaks, in usability terms: the tags change at once, and policy acts on the new kind of qube while the old system still runs. Then the cause and the fix. No security-grounds paragraph and no "compromised qube". 4.3 isn't affected. Then a bold Testing and verification spoiler (3 to 5 sentences plus the decisive A2 lines of the stock and patched runs, unit tests 2 failed / 42 passed), one plain fold with the decisive lines, `Fixes QubesOS/qubes-issues#11418`, and the one-sentence disclosure.
2. Minimal edit: delete only the "Security grounds:" sentence from the old body. Cost: the old body keeps its 1400-line folds and the old `Models used:` trailer, against the 15 Dec "decisive lines only" rule.
3. Mention the pending extension-side design in the body. Cost: the body should describe the code on the branch. The discussion is already in the thread, and repeating it is noise.

Preference: 1. The guide's section 6 puts the contributor median near 60 visible words. marmarek (15 Dec) asked that testing info stay out of the visible text, and the user asked for decisive lines only.

## Steps

1. Council round 1 (`--kind plan`) on this plan, DECISION.md and FACTS.md.
2. Shape round (`--kind shape`) on the unchanged tree 38f107f4 (fb2b66d8..452403495fdd), recording `git rev-parse HEAD^{tree}`.
3. prose_writer.py `--kind pr-body` with FACTS.md, the diff and three maintainer bodies. Then one cut-only `--kind prose` round, then style-check `--kind pr-body`.
4. Queue `RESUBMIT-V3-core-admin-2-PR-1041` as `pr-keep`, with no bundle and no reply file, since nobody asked for this change.

## Choice (after round 1)

A for the code: no push, kind `pr-keep`. A constrained 1 for the body (GPT 6.3 Astra, round 1): the quoted paragraphs stay verbatim except the security claim, the verification paragraph moves into the spoiler, one visible sentence states the `pre-set` limitation, and there are plain folds for stock, this commit, and unit tests. The proof README gets the same one-sentence correction through proof-for-publish, and the body links it as PROOF_URL. Shape round 1 (GPT 6.3 Astra): shrink to no core-admin change. That confirms not pushing code, and closing is the maintainer's answer to our question.
