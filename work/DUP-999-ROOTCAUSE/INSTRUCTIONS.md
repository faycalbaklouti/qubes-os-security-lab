# Instructions that answer the #999 root causes

Answer to question 5 of the DUP-999-ROOTCAUSE brief. Each rule is worded so it can be pasted into the file named in its "Goes into" line. "Cause" refers to the numbered root causes in REPORT.md section 3.1. "Case" says which failure it covers: A, a rule existed but was lost, outranked or worded too loosely; B, no rule covered it. Every rule ends with how it is checked, and none of the checks relies on the author remembering the rule.

The short version: four process changes do most of the work. A second review that asks what to delete, run on the exact tree that ships. No code or replies from orchestrator and monitor sessions. A review that ends in an error counts as not done. One script, run by the judge at the end, that fails on numbers.

## 1. Code generation

### CG1. Name the owner before writing code

Text: "Add a fourth line to the three-line note: `Owner: <the function or object that holds the state the bug is about>. Places this patch will change: <list>.` If two of those places would compute, filter or schedule the same thing, the logic goes into the owner and the others call it."

Cause 2. Case B. Goes into: `qubes-code-quality` C1.2; ISSUE-FIX-RULES, the step for the fix; EXP-RULES rule 5; KIT-RULES rule 6.

Check: the shape reviewer (P1) lists, with file and line, every place in the diff that computes or filters the same thing. More than one is a "shrink" verdict. For #999 the owner line would have read "`Firewall.save()` arms the timer; `load()` and `clone()` must arm it the same way".

### CG2. A patch may not add a second place that does the same job

Text: "Before adding a loop, a filter, a condition or an `except` block, search the file for the expression. If it exists, call it or extend it. Record in the lane note: `<expression>: N places on base, M on head`. M greater than N needs one sentence of reason."

Cause 2. Case B. Goes into: `qubes-code-quality` C1.3 (it already cites #999 for "a third pass").

Check: the counts are in the note; `shape_check.py` reports `same-stmt` and `prod-copy` as warnings that each need that sentence. For #999 the note would have read "expiry test: 1 place on base, 6 on head".

### CG3. Briefs state the problem, never the patch

Text: "A brief for a fix lane gives the symptom, the reproducer with its expected output, the question 'which function owns this state', and the list of behaviours that must keep working. It does not name functions to change, does not list test cases to write, and does not say ALL or EVERY about edge cases."

Cause 2 (the 1 Dec and 3 Dec briefs prescribed the per-symptom design and the pre-check Marek rejected). Case A for "minimal", which the same briefs carried and then overrode. Goes into: BRIEF.md (rules for writing lane briefs); the orchestrator's own checklist.

Check: before a brief is sent, the orchestrator answers in the lane dir: "Does the brief name a function to change or a test to write? (no)". A judge that finds such a line returns the item.

### CG4. Reviewer findings are triaged, not appended

Text: "Each finding from a break review gets one outcome in the lane note: (a) fixed by changing the owner, with no new branch; (b) fixed with a new branch, allowed only when the failure was reproduced on the built package in its real environment; (c) present on `main` as well: recorded in the tracker as its own item, never folded into this PR; (d) rejected: needs a mock or a hypothetical caller to be reachable. Record `git diff --shortstat` before and after the round. If the diff grew, a (b) entry must say why."

Cause 1. Case A (the rule "minimal" lost to "Adversarially challenge EVERY claim and patch") and B. Goes into: `qubes-code-quality` new rule C3.7; EXP-RULES; the judge templates.

Check: the judge reads the triage list and the two shortstat lines. Growth without a (b) entry is a "no" in C8.

### CG5. Tests follow behaviour, in the module's own fixtures, within a budget

Text: "One test per user-visible behaviour named in the commit message. Put it in the existing test class with the existing fixtures; `references/repos.md` gets a fixtures line per repository (for qubes-core-admin: `TestVM` and `TC_10_Firewall` in `qubes/tests/firewall.py`, `TestQubesDB` in `qubes/tests/vm/qubesvm.py`). No new test class or `setUp` when an existing one can host the test. No asserts on private names of the code under test. No test whose only purpose is to reach a guard or raise coverage. Once the added tests exceed 60 code lines, they may not exceed 3 lines per added non-test code line, unless a maintainer asked for more tests. An existing test is edited only when the behaviour it tests is the bug, and then the description says so in one sentence."

Cause 4. Case B. Goes into: `qubes-code-quality` C4 (new C4.7), `references/repos.md` (a "fixtures" line per repository).

Check: `shape_check.py` `test-ratio` (FAIL; `--tests-requested` only with the maintainer's sentence quoted in the note), `test-copy`, `private`, `old-tests` (warnings that need a sentence each). The 3 to 1 limit is ours: two of six maintainer PRs with tests exceed it, and the feature #999 repairs came with 15 test code lines.

### CG6. Orchestrator, monitor and judge sessions never edit a target repository

Text: "Code is written by an implementation lane on the model the routing table names for implementation, started with a fresh context. It loads `qubes-code-quality` before its first read of the repository. It edits files in a checkout; it does not send string-replace scripts over ssh. After its last edit it reads every touched function in full, not the diff, before running the checks."

Cause 7 (and cause 5 for revisions). Case A: the routing rule existed but sat under "Subagent Model Routing", so a root that patched by itself never met it. Goes into: both AGENTS.md files (section on routing), BRIEF.md, REVIEW-RULES.

Check: the judge compares the session that produced the commit with the list of root and monitor sessions; a commit from one of those is refused. The commit's lane dir must hold the "skills loaded" line (E2).

### CG7. Nobody speaks for a maintainer

Text: "A review may cite a maintainer's past comment with its link as evidence. A design preference that has no such link is the reviewer's own and goes through CG4 like any finding. Role-play reviews ('act as @name') produce no requirements."

Cause 6. Case B. Goes into: `qubes-code-quality` C1.2 and C6.3; the reviewer brief templates.

Check: every "the maintainer would want" line in a review carries a link; the judge deletes the others before triage.

## 2. Revising after a review

### RV1. A clock, not an adjective

Text: "No push and no reply on a PR within 24 hours of a review by another person (1 hour for a question that needs no code change), unless the maintainer asked for speed in words."

Cause 5. Case A: the old rules said "instant" and "long human comment", and a push 6 minutes after a one-line comment broke neither. Goes into: REVIEW-RULES, `qubes-code-quality` C6.2, `qubes-description-quality` D5.1, both AGENTS.md files (replace the two "instant replies" sentences).

Check: `shape_check.py` `review-gap` (FAIL under 24 h; `--speed-requested` only with the maintainer's sentence quoted in the note).

### RV2. Do what was asked, and only that

Text: "Write the maintainer's comment in one sentence in the lane note, then two lists: asked for, not asked for. The revision contains only the first list. Anything else found on the way (for #999, the flaw in the maintainer's own `test_006`) is a question to the maintainer or its own PR."

Cause 5. Case B. Goes into: REVIEW-RULES step 2, `qubes-code-quality` C6.3.

Check: the shape reviewer compares the revision's hunks with the "asked for" list.

### RV3. A revision that answers "too much" must not be larger

Text: "When the comment is about duplication, complexity or size, record `git diff --shortstat` against the base before and after. If the revision is larger, stop and plan again."

Cause 5 (the answer to "duplicates code" added 55 lines). Case B. Goes into: REVIEW-RULES, `qubes-code-quality` C6.

Check: the two lines in the note; the judge refuses growth.

### RV4. The monitor queues, it does not fix

Text: "A watcher or monitor session that sees a review writes the item to the queue with the comment's link and stops. The revision is written by an implementation lane (CG6), shape-reviewed on its final tree (P1, P2), and posted by a judge."

Causes 5 and 7. Case A (compaction of a long-lived session) and B. Goes into: both AGENTS.md files (comment handling), REVIEW-RULES.

Check: same as CG6.

### RV5. The reply

Text: "At most two sentences and 40 words: what changed and where. No account of other fixes, no adjectives about the comment, nothing the diff already shows."

Cause 5 (a 91-word reply that restated the diff and announced an unrequested fix). Case B on 11 Dec; today D5.2 covers part of it. Goes into: `qubes-description-quality` D5.2 (add the 40-word figure and "no account of other fixes").

Check: word count by the judge.

## 3. Who reviews what, and when

### P1. Two reviews with different questions, neither by the author

The break review stays as it is: it tries to refute the fix, and its findings go through CG4.

The shape review is new and runs last, on the final tree. The reviewer acts as the repository's maintainer and may only remove. It answers in writing:

1. In one sentence, the smallest change that fixes the reported symptom. Does the diff do only that?
2. Which function owns the state? List every place in the diff that computes, filters or schedules the same thing, with file and line.
3. Which existing helper, constant or test fixture in the repository already does part of this? Name what was searched.
4. Which hunks, branches and tests would you delete? Which tests exercise a guard instead of a behaviour?
5. What changes beyond the bug: operators, defaults, public behaviour, existing tests?

Verdict: "ship" or "shrink", with the list. It adds no code and proposes no new branch.

Causes 1 and 3. Case B. Goes into: PROOF-RULES ("Maintainer-view pre-review" section: replace the paragraph with these five questions), `qubes-code-quality` section 9 (new row), the reviewer brief templates.

### P2. Review the tree that ships

Text: "The shape reviewer records `git rev-parse HEAD^{tree}`. The judge signs and pushes only when the tree it holds equals that hash. Any edit after the shape review needs a new shape review. A diff written by a reviewer is new code: it goes to the implementation lane and gets its own shape review from someone else."

Cause 3 (no head of #999 was reviewed before it was pushed; the third head was a reviewer's own diff, pushed 13 minutes after it was written). Case B. Goes into: `qubes-code-quality` C5.4 (beside "the signed tree equals the tested tree") and row 12 of its table; the judge templates.

Check: mechanical, by comparing two hashes.

### P3. Order

New work: implementation lane, break review, triage (CG4), shape review on the final tree, end-of-task gate (E1), judge. A revision: wait (RV1), implementation lane, shape review, gate, judge.

### P4. A new rule is applied to what is already open

Text: "When a rule or skill that governs code or text changes, a sweep lane runs the gate (E1) and the shape review on every open item of ours within 48 hours and queues what fails through REVIEW-RULES. It never rewrites text a person has quoted, and RV1 still applies."

Evidence: the rules of 12 and 14 Dec reached new work only. After them #999 was proven live, had its description edited twice and was swept once, and nobody looked at its code again. Case A. Goes into: BRIEF.md, `ops/RESUME.md` (as a standing job).

Check: the sweep's table lists every open item with its gate result.

### P5. The independent review comes from another model family

Text: "The shape review is done by a model family other than the one that wrote the code. A review by the author's family does not count as the independent one."

Causes 6 and 7 (Carbon reviewed Carbon, Neon reviewed Neon). Case B. Goes into: both AGENTS.md files (section 2), the lane launcher.

Check: the judge reads both model names from the lane configs.

### P6. A review that did not finish did not happen

Text: "A review session that ends in a provider error, a refusal, a timeout or an empty result is recorded as `not done`, with the reason. The item does not move on until that review has finished on another route of the same family, or a judge has written down that no route works and which family replaced it. A row in a bulk review (one line among 80 patches) is not the review of a PR."

Evidence: both Fable 5.2 reviews of this fix ended with `Upstream provider "bedrock" is currently unavailable` (2 and 3 Dec) and returned nothing. Nobody re-ran them; the substitute on 3 Dec was a Gemini review of 80 patches that gave this one a "PASS" row. Case A: "A model refusal is not verification" was in AGENTS.md, but it names refusals, not errors. Goes into: both AGENTS.md files (beside the refusal rule), the verifier lane template, the judge templates.

Check: the judge reads each review lane's STATUS and the end of its transcript; an error, a refusal or an empty final message means the review is missing.

## 4. Prose generation

### PR1. The budget wins over additions

Text: "When a rule requires new material in a body (traces, security grounds, a screenshot), the editor moves other visible text into a fold or the proof folder until the visible text is inside the budget (250 words for a PR, 300 for an issue). An edit that leaves the body over budget is not posted."

Evidence: #999's body went from 140 to 368 to 448 visible words through two judge edits that each obeyed a new rule. Case A (a newer rule outranked the earlier ones). Goes into: `qubes-description-quality` D2.4 and D2.9, CLARITY-RULES, PROOF-RULES (the body-edit step).

Check: `shape_check.py` `words` (FAIL).

### PR2. Regenerate, don't append

Text: "After any change to the code or the rules, write the description again from the D1 fact list and the final diff. Do not add a section to the old text. No headings; a table only when it replaces prose and has at most 3 rows."

Case A. Goes into: `qubes-description-quality` D2.9, CLARITY-RULES.

Check: `words` counts headings outside folds and code blocks (FAIL); the judge compares the table size.

### PR3. The first sentence states what the user sees

Text: "The first sentence names no file, function, option or identifier. Code names start in the cause paragraph."

Evidence: 13 of our 15 largest open PRs open with code names; 2 of the 15 maintainer PRs do. Case A: "lead with the point ... before any file path, struct name, or commit SHA" has been in the global rules since 10 Dec. Goes into: `qubes-description-quality` D6 row 2 (already there; make it mechanical).

Check: `shape_check.py` `lead` (a warning that needs a rewrite or one sentence).

### PR4. Replies

RV5 above. For answers to questions, D5.3 stands.

### PR5. Issues

The D3 budgets stand. Add: "An issue that has a PR is at most 3 sentences and the link." (ben's steer of 12 Dec, already in D3.1; add the number.)

Check: word count by the judge.

### PR6. Text is written after the shape review

Text: "The prose lane starts when the shape review says 'ship'. It reads the final diff and the proof README, never an earlier body or the lane's own log."

Reason: a description written before the code settles gets patched instead of rewritten (PR2). Case B. Goes into: `qubes-description-quality` D1.1, the judge templates.

## 5. The mechanical end-of-task gate (covers case A)

### E1. `shape_check.py`

`data/shape_check.py <token-file> <owner/repo> <number>` checks an open PR as it is. `shape_check.py <token-file> <our fork> <base...head> [--review-pr OWNER/REPO#N] [--body FILE]` checks a branch before it is pushed: with `--review-pr` for a revision (reviews and description come from the PR), with `--body` for a new PR (the draft description). On #999 the two forms agree on every check except `review-gap`, which for a branch is measured from the time of the run, because that is when the push would happen.

The judge runs it, not the author, and pastes the output into its note. FAIL blocks. Each WARN needs one sentence in the lane note: fixed, or the reason. Exit 2 means the check could not run and is not a verdict.

| Check | Level | Limit | Rule |
|---|---|---|---|
| `size` | WARN | more than 30 changed non-test code lines | C3.1 |
| `test-ratio` | FAIL | more than 3 test code lines per non-test code line, once tests exceed 60 lines (`--tests-requested` makes it a warning) | CG5 |
| `prod-copy` | WARN | a block of 4+ code lines that occurs twice in non-test code | CG2 |
| `test-copy` | WARN | a block of 5+ test code lines that occurs 3 or more times | CG5 |
| `same-stmt` | WARN | one statement of 30+ characters written 3 or more times in non-test code | CG2 |
| `old-tests` | WARN | lines removed from existing test files | CG5 |
| `private` | WARN | more than 5 added test lines use `_private` names | CG5 |
| `review-gap` | FAIL | less than 24 h between the last review by another person and the push (`--speed-requested` makes it a warning) | RV1 |
| `words` | FAIL | more than 250 visible words, or a heading outside folds and code blocks | PR1, PR2 |
| `lead` | WARN | the first sentence names code | PR3 |

Calibration on 30 PRs (`data/shape_check_30prs.json`): all 15 of our largest open PRs fail (`words` 15, `test-ratio` 5, `review-gap` 2); 8 of 15 merged maintainer PRs of the same size would (`review-gap` 7, `test-ratio` 2, `words` 0). So `review-gap` and `test-ratio` are rules for us, not a description of how maintainers work: a maintainer's quick revision is read by a colleague, ours is read as machine output, and palainp asked for the distance.

`prod-copy` warns on 6 of ours and 8 of theirs, `test-copy` on 6 and 5, so they cannot be FAIL: copy-paste does not separate our work from theirs, and the logic duplication Marek named is invisible to them. That part needs the shape review (P1), not a script.

#999 today: FAIL on `test-ratio` (3.8), `review-gap` (0.1 h) and `words` (448), and six warnings (`data/shape_check_pr999.txt`).

### E2. Rules must not depend on what a long session remembers

- Root and monitor sessions write no code and no public text (CG6, RV4). That removes the two cases found here: a skill dropped by a compaction at 19:00 and reloaded after the code was written, and rules sitting in a context of several hundred thousand tokens.
- A lane's header lists its skills. The lane loads them before its first read of the repository and writes `skills loaded: <name> <first 8 of sha256> <UTC time>` in its note. After any compaction it loads them again before the next edit or post and writes the line again. The judge checks that the last such line is later than the last compaction and earlier than the last edit.
- The final tables of the skills (C8, D6) are filled in by the judge, in a fresh session, with evidence per row. The author's own pass does not count.

Goes into: the lane header file, the lane runner (it can append the compaction time to the lane note), both skills' last sections, the judge templates.

### E3. Limits are numbers

Text: "A rule that sets a limit gives a number and a unit. Replace 'instant', 'long', 'minimal', 'small' and 'brief' wherever a rule depends on them."

Evidence: "minimal" stood in every author brief and bound nothing; "instant replies ... after a long human comment" did not cover a 6-minute push after a one-line comment; "reviewability" was read as lint and merge cleanliness. Case A. Goes into: both AGENTS.md files and both skills, as an editing rule for whoever changes them.

### E4. A card that survives compaction

AGENTS.md is in the system prompt, so a compaction cannot drop it. Add this card to both files, and nothing longer:

    Before any push, PR, PR edit or review reply:
    1. I am not a root, monitor or watcher session (those queue the item and stop).
    2. A shape review says "ship" for this exact tree (hash in the note).
    3. shape_check.py output is in the note: no FAIL, one sentence per WARN.
    4. The last review by another person is 24 h old, or they asked for speed (quote).
    5. The description was written again from the final diff and is inside its budget.

## 6. Where each rule goes

| File | Rules |
|---|---|
| `qubes-code-quality` SKILL.md | CG1 (C1.2), CG2 (C1.3), CG4 (new C3.7), CG5 (new C4.7), CG7 (C1.2, C6.3), RV1-RV3 (C6), P1 and P2 (C5.4, section 9 rows: shape review on the final tree; tree hash; shape_check output) |
| `qubes-code-quality` references/repos.md | CG5: one "fixtures" line per repository |
| `qubes-description-quality` SKILL.md | PR1 (D2.4), PR2 (D2.9), PR3 (D6 row 2), PR5 (D3.1), PR6 (D1.1), RV5 (D5.2), E1 (D6: run `shape_check.py`) |
| REVIEW-RULES.md | RV1-RV5, P3 |
| PROOF-RULES.md, CLARITY-RULES.md | P1 (the five questions), PR1, PR2 |
| ISSUE-FIX-RULES.md, EXP-RULES.md, KIT-RULES.md | CG1, CG4, CG5 |
| BRIEF.md and the lane header | CG3, CG6, E2, P4 |
| Both AGENTS.md files | CG6, RV1, RV4, P5, P6, E3, E4 |
| Judge templates | CG4, P2, P6, E1, E2 |
| Tracker tools | `shape_check.py`, `dupdetect.py`, `measure_prs.py` from `data/` (the style-check lane can fold them into its checker) |

## 7. What would have happened to #999 under these rules

| Moment | Rule that fires | Effect |
|---|---|---|
| 1 and 3 Dec briefs | CG3 | The briefs carry the symptom and "who owns the timer", not "re-schedule in `load()` and `clone()`" or the `expire=` pre-check |
| 2 and 3 Dec reviews | P5, P6 | The two Fable reviews that died of provider errors are run again, so one review comes from outside the family that wrote the code |
| 2 and 4 Dec reviews | CG4, CG7 | The closed-loop, NTP and "no file on disk" scenarios end as (d) or as tracker notes; the role-played preferences are dropped |
| 4 Dec 16:47 rewrite and 22:11 push | P2, CG6 | The rewritten tree needs a shape review before it can be signed; the root may not write it, and a reviewer's own diff cannot go out as the reviewed tree |
| 4 Dec PR | P1, E1 | The shape review's answer to question 2 lists every place that arms or cancels the one timer; `test-ratio` fails at 3.3 (276 test lines for 84) |
| 11 Dec 19:17 | RV1, RV4 | The monitor queues the comment; nothing is pushed for a day |
| The revision | RV2, RV3, P1 | `_expire_rules()` does what was asked, the upstream test is left alone or raised as a question, and the diff shrinks |
| 12 and 14 Dec body edits | PR1, PR2 | The Tested section replaces text instead of joining it; the body stays under 250 words |
| 12 Dec, new rules | P4 | #999 is re-checked within two days instead of being found by the maintainer |
