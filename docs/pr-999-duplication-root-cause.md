# Why our PR qubes-core-admin#999 duplicated code, and what we changed

Marek Marczykowski-Górecki, the Qubes OS lead maintainer, found duplicated logic in our pull request [QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999) when he reviewed it on 11 December. In that version, the timer that expires firewall rules held two copies of the code that drops expired rules, although the save method already skips them. On 14 December he named the PR as an example of low code quality in our PRs. By then the PR added 589 lines to close one gap in a timer he had written in 44 lines in 2018.

The cause is mostly [our process](#why-it-happened), not one model. Our reviews asked how to break the patch, and we answered each finding with more code and more tests. We pushed all seven versions without first reviewing the exact code we pushed. The orchestrating sessions that coordinate our work wrote six of them themselves and pushed all seven. Before Marek's review, six reviews finished. All six ran on [the two models that wrote v1 to v7](#who-wrote-and-who-checked-each-version). Two more reviews ran on a different model family, and both ended in provider errors. So from the 3 December patch through v7, every finished review came from the authors' own model family.

On 15 December at 13:26 UTC we pushed v8 ([`31f22512`](https://github.com/QubesOS/qubes-core-admin/pull/999/commits/31f2251218f70cd5e64e65e17a3a05890d726e6f)), one commit of +111/-14 instead of +589/-26. Implementation sessions wrote it, and reviewers who could only ask for removals checked the exact tree we pushed. [Our reply on the PR](https://github.com/QubesOS/qubes-core-admin/pull/999#issuecomment-7736512086) lists what was removed and asks Marek whether he prefers the design he suggested.

Since 14 December [our rules](#what-we-changed) require the last review of every patch to look at the exact tree that will be pushed. That reviewer comes from another model family than the author and may only ask for removals. Orchestrating and comment-watching sessions may no longer write code.

Apart from v8 and the rule changes, the facts below come from a read-only study made on 14 December. The study used the seven versions on GitHub, the transcripts of the AI sessions that wrote and reviewed them, and the rule files those sessions had at each step. For comparison it also measured our other PRs and the maintainers' own.

## What Marek flagged

The PR is about temporary firewall rules, such as the ones Qube Settings creates with "Allow full access for ... min". After `qubesd` restarts, or when the rules are cloned, for example into a disposable, nothing arms their expiry timer, so they stay active after they expire ([QubesOS/qubes-issues#11319](https://github.com/QubesOS/qubes-issues/issues/11319)). Marek wrote that timer in 2018.

He reviewed v5 (`30326076`, pushed 10 December) on 11 December at 19:15 UTC, with this comment on `qubes/firewall.py`:

> This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`. And the fragment below duplicates it even more. I think this could be improved by `_expire_rules()` doing just that - removing expired rules from `self.rules` and return some useful information (for example if any rule was expired, or maybe time of the next expiring rule) - to be used by the caller to call save, firing an event or similar when needed.

At 19:37 UTC he added a second comment, on a check in `qubes/vm/mix/net.py` that scanned `firewall.xml` before loading it:

> This looks like excessive micro-optimization. It's okay to simply always load firewall on domain load

On 14 December he was asked in the audit's Matrix status room which of our PRs had low code quality. He answered: "For example the amount of duplication in https://github.com/QubesOS/qubes-core-admin/pull/999". He didn't say whether he meant v5 or v7, the version on GitHub that day.

## What v5 and v7 duplicated

Until 15 December the PR went through seven versions: v1 was the first push, and v2 to v7 each replaced the one before. Marek reviewed v5, and v6 and v7 answered his two comments.

### In v5, the version Marek reviewed

Line numbers are in [`qubes/firewall.py` at v5](https://github.com/QubesOS/qubes-core-admin/blob/303260767ba7/qubes/firewall.py) (`30326076`), unless a row names another file.

| Repeated logic | Lines |
|---|---|
| The same "drop expired rules" fragment, once for each branch of "does the file exist" | 526-530 and 535-539 |
| The "is this rule expired" test, written six times in three functions, where `main` has it once in this code | 526, 529, 535, 538, 565, 598 |
| Six loops over the rule list in the expiry code, where `main` has one | 526, 529, 535, 538, 564, 597 |
| A timer callback that drops expired rules and then calls `save()`, which skips them again while writing | 528-533 against 597-599 |
| "Does `firewall.xml` exist" asked twice, and again in `net.py`, which also scans the bytes of the file before parsing it | 489 and 524, `net.py` 790 and 795 |

So a timer run parses the file again and then walks the rule list four times. A line-based clone detector finds no copied lines outside the tests in v5. The copies are three code lines long or written differently each time.

### In v7, after his review

The two revisions of 11 December removed the repeated filter and the byte scan. Other duplication remained in v7 (`cbb0d313`), the version on GitHub until 15 December. Line numbers are in [`qubes/firewall.py` at v7](https://github.com/QubesOS/qubes-core-admin/blob/cbb0d31331fb/qubes/firewall.py) unless a row names another file, and "tests" means `qubes/tests/firewall.py`.

| Repeated logic | Lines |
|---|---|
| Two functions compute the earliest expiry. The load and clone paths use one, `save()` uses the other | 517-522 and 534-544 |
| The expiry test written out again inline, next to the `Expire.expired` property, which v7 also changed from `<` to `<=` | 537 and 244 |
| The timer callback redoes the work of `save()`. It drops rules, calls `save()` or fires the event itself, then re-arms the timer that `save()` also re-arms | 550-584 against 610-641 |
| `load()` is split in two so the callback can read the file again, which then needs a "has file" branch | 486-508 and 558-570 |
| One timer handle is cancelled from five places, and `vm in app.domains` is checked twice | 552 and 588 (method 604-608), `net.py` 803 and 807, `app.py` 1995-1996, and guards at 553 and 583 |
| The same four-exception `except` with a warning, in two files | 571-581, `net.py` 788-798 |
| A new test class with its own 64-line store setup and 38-line mock helper. The QubesDB spy is built three times, the patch stack is entered three times, and the clock is mocked in three tests | tests 638-701 and 732-769, spy 777, 818 and 945, stack 784, 825 and 950, clock 829, 879 and 1058 |

The v7 tests don't use the fixtures the repository already has. One is `TestQubesDB`, a recording fake QubesDB at line 106 of `qubes/tests/vm/qubesvm.py`. The other is the store setup at line 651 of `qubes/tests/app.py`.

### How the PR grew

| Version, pushed (UTC) | Lines +/- | Code lines: fix / tests |
|---|---|---|
| v1 `faa65c9d`, 4 Dec 16:54 | +505/-22 | 84 / 276 |
| v2 `70277d14`, 4 Dec 18:46 | +505/-22 | same tree, now signed |
| v3 `7d584197`, 4 Dec 22:11 | +486/-24 | 76 / 271 |
| v4 `bf09b2a9`, 7 Dec 23:24 | +493/-24 | 77 / 273 |
| v5 `30326076`, 10 Dec 13:58 | +543/-24 | 76 / 301 |
| v6 `a9100f49`, 11 Dec 19:30 | +598/-26 | 93 / 330 |
| v7 `cbb0d313`, 11 Dec 19:43 | +589/-26 | 87 / 331 |

v6 answered the comment about duplicated code, and it made the PR 55 lines longer. In v7 the tests outweigh the fix 3.8 to 1 (331 to 87 code lines). Also, 22 added test lines reach into private names such as `_expire_timer`. v8 replaced v7 on 15 December with one commit of +111/-14.

<details>
<summary>Copied lines, expiry tests and loops over the rules, version by version</summary>

| Version | Copied lines (largest block) | Expiry tests / loops |
|---|---|---|
| v1 | 96, 26.7% (20) | 4 / 4 |
| v2 | same tree as v1 | |
| v3 | 60, 17.3% (13) | 6 / 6 |
| v4 | 60, 17.1% (13) | 6 / 6 |
| v5 | 60, 15.9% (13) | 6 / 6 |
| v6 | 68, 16.1% (16) | 1 / 3 |
| v7 | 68, 16.3% (16) | 1 / 3 |

A copied line is an added code line inside a block of 4 or more consecutive code lines that occurs at least twice in the files after the change, with string and number literals normalised. The detector is [`dupdetect.py`](../skills/qubes-description-quality/tools/dupdetect.py). Its normalisation and test-file functions hold the exact rules for code lines and test files. The largest block is counted in code lines. The last column gives how often the expiry test is written and how many loops go over the rules, both counted in the expiry functions plus `save()`. On `main` both are 1.

All copied lines are in tests, except 8 in v3 and v4. In v7 there are 10 copied blocks. The largest covers 16 code lines at lines 815-832 of `qubes/tests/firewall.py`: most of it repeats lines 774-788, and its last lines repeat the clock mock at line 1058.

</details>

### Compared with Marek's own change

Marek wrote the current expiry timer in 2018 in two commits, 44 added lines in all. The first, [`5e89b232`][c5e89] (+22/-10), replaced a systemd timer with a timer inside `qubesd`. The second, [`340b8dbf`][c340b] (+22), added one test to the existing `TC_10_Firewall` class.

The PR repairs one gap in that timer: nothing arms it when the rules are loaded or cloned. v7 did so with +589/-26, about 13 times as many added lines as his two commits, and with 453 added test lines against 22. The sessions that later rewrote the PR put the needed fix this way: one shared helper that schedules the expiry, called from the methods that load, clone and save the rules. It also needed the firewall to load whenever `qubesd` loads a qube.

In v8 the timer only calls the save method, which now drops expired rules, and one helper finds the next expiry for loading, cloning and saving. Saving still walks the rules twice, and [the reply](https://github.com/QubesOS/qubes-core-admin/pull/999#issuecomment-7736512086) asks Marek whether he prefers the design from his review.

## Who wrote and who checked each version

Our setup has long-running orchestrating sessions. They plan the work and start short task sessions for single jobs, such as writing a patch, reviewing it or writing a text. Until 14 December nothing stopped orchestrating sessions from writing code themselves, and for #999 they did. Expand "Models and checks by step" below the table for the model behind each step.

| Version | Who wrote it, and what checked it before the push |
|---|---|
| Patches before the PR, 1-3 Dec | Three task sessions. Reviews tried to break them, and a bulk review passed the 3 December patch. |
| v1, v2, 4 Dec | The orchestrating session that opened the PR. The only review looked at an earlier commit, not at v1. |
| v3, 4 Dec | A review session wrote a replacement diff, and the session that opened the PR pushed it unchanged. Nothing checked it. |
| v4, 7 Dec | The session that opened the PR, as a rebase. Unit tests, pylint and mypy ran. |
| v5, 10 Dec | The orchestrating session that watched GitHub comments. Nobody reviewed the fix. |
| v6, v7, 11 Dec | The comment-watching session again. Only unit tests and linters ran. |
| v8, 15 Dec | Two implementation sessions, the second starting from the first one's draft. Three reviewers, two of them from other model families, could only ask for removals. After one deletion they passed the exact tree that was pushed. |

<details>
<summary>Models and checks by step</summary>

| Who | Model |
|---|---|
| Task sessions, 1-3 Dec | Gemini 4 Neon (xhigh), Claude Opus 5.5, Gemini 4 Carbon (high) |
| The session that opened the PR: v1, v2, v4 | Gemini 4 Carbon (high) |
| The review session that wrote v3 | Gemini 4 Carbon (high) |
| The comment-watching session: v5, v6, v7 | Gemini 4 Neon (xhigh) |
| The six reviews that finished before Marek's | Gemini 4 Carbon four times, Gemini 4 Neon twice |
| The two reviews that ended in provider errors | Claude Fable 5.2 |
| The implementation model our rules named on 4 and 11 Dec | Claude Opus 5.5 |
| v8 | Claude Fable 5.2, from a draft by Claude Opus 5.5, with three test lines from an earlier revision whose model wasn't recorded |
| The code reviewers of v8 | GPT 6.3 Astra and Gemini 4 Neon, from other model families, and Claude Opus 5.5 |
| v8, its other steps as its PR body lists them | Finding by Gemini 4 Carbon. Verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2. Text by Claude Opus 5.5. Text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2. |

The v8 rows come from its PR body and from the record of the sessions that wrote it. Every other row comes from the study's transcripts and rule records.

1. 1 Dec, 21:17-21:51. A task session on Gemini 4 Neon (xhigh) wrote one qubes-core-admin patch for seven findings. Its brief said "re-schedule `_expire_rules` in `Firewall.load()` and `Firewall.clone()`". A hostile audit on 2 December (Gemini 4 Carbon) followed, and the patch was withdrawn.
2. 2 Dec, 15:28-16:23. A task session on Claude Opus 5.5, started by an orchestrating session on GPT-6-sol, wrote the first focused fix: +180/-7, 144 lines of it tests. After review it added +295/-58 more, and its own report said "still not ready to submit". A Gemini 4 Carbon review told to find a counterexample answered "DO NOT SUBMIT AS-IS". A Claude Fable 5.2 review started beside it ended in a provider error and delivered nothing.
3. 3 Dec, 00:44-05:10. A task session on Gemini 4 Carbon (high), with one compaction, wrote the patch published in this tracker in commit `49edce32`: 413 added lines and 5 tests. Its brief prescribed the "contains `expire=`" pre-check. A Gemini 4 Carbon review blocked it with three defects, which were fixed before export. Afterwards a Claude Fable 5.2 review of 48 patches ended in provider errors, and a Gemini 4 Neon review of 80 patches gave this one "PASS" in a table row.
4. 4 Dec, 16:07-16:54. The orchestrating session that opened the PR ran on Gemini 4 Carbon (high) and had compacted at 15:51. It rewrote the patch with a 15 KB inline replace script, rewrote it again in 3 minutes after the review, and opened #999 as v1, unsigned. The review was a four-point list of defects by Gemini 4 Carbon on commit `c0dfd035`. The pushed `faa65c9d` was not reviewed.
5. 4 Dec, 18:46. The same session pushed v2, the same tree signed with a new key. Only the signing bot checked it.
6. 4 Dec, 20:32-22:11. A review session on Gemini 4 Carbon (high) role-played Marek and HW42 and wrote a replacement diff. The orchestrating session pushed it as v3 13 minutes later, line for line: the byte scan, the split `_load_rules`, the early-wakeup checks. Nothing checked it, because the reviewer was the author.
7. 7 Dec, 23:24. The same session pushed v4, a rebase after upstream removed helpers. It was checked with unit tests, pylint and mypy.
8. 10 Dec, 13:11-13:58. The session that watched GitHub comments and its audit task session both ran on Gemini 4 Neon (xhigh). The audit reported that the PR "drops expiration timers ... on error paths". The fix added `try/finally` and a new test and went out as v5 without a review.
9. 11 Dec, 19:17-19:30. The same comment-watching session resumed work 17 minutes after a compaction and pushed v6 (+55 lines) at 19:30, with a 91-word reply and a description edit. Unit tests, black, pylint and mypy ran in a container. There was no reviewer and no live test.
10. 11 Dec, 19:37-19:43. The same session pushed v7, a one-sentence reply and a description edit, with the same checks.
11. 12 Dec, 08:55-20:08. A test session on Claude Opus 5.5 ran a live before-and-after proof of `cbb0d313`. It checked behaviour only.
12. 12 Dec, 14:01 and 20:17. Sessions on Claude Opus 5.5 added the title tag and grew the description from 1,054 to 10,579 characters, with tables and folds. Their review judged prose only.
13. 12-13 Dec. A review sweep, whose model the study did not look up, noted "both points are in the head". It did no code review.
14. 14 Dec, 04:37. A session on Claude Opus 5.5 added three sentences of security grounds to the description. It judged prose only.
15. 14 Dec 11:44 to 15 Dec 13:26. Implementation sessions listed the duplication and wrote v8. Until 12:08 on 14 December, Claude Opus 5.5 made an analysis and a draft that was never committed. After that, Claude Fable 5.2 made every committed edit, starting from that draft. Of the final 111 added lines, 60 match the draft, and three test lines came from an earlier revision whose model wasn't recorded. In the first round of a removal-only review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, two of the three asked to delete one test. In the next two rounds all three passed the tree that a separate posting step pushed on 15 December at 13:26 as `31f22512`.

</details>

Eight review sessions were started on the fix before Marek saw it, not counting the audit that led to the withdrawal of the 1 December patch. Two of them ran on a different model family from the other six, and both ended in provider errors and returned nothing. The six that finished ran on the two models that wrote v1 to v7. Four of them were asked only to break the patch. One was a bulk review that passed it as one row in a table of 80 patches, and one role-played Marek and HW42 and wrote the replacement that became v3.

No step that wrote v1 to v7 saw a model switch, a refusal or a fallback to another model. Each of those steps ran on one model, and its only errors were dropped connections. Later sessions tested v7 live and edited its description on 12 and 14 December. They checked behaviour and prose, not the code.

## Why it happened

The study ranks seven causes by how much each one contributed.

1. Seven of the eight review briefs asked only for defects, and we answered each finding with a new branch and a test.

   Those seven are the four reviews that hunted defects, the bulk review and the two that ended in errors. The eighth asked for the role-play of cause 6. None of the briefs mentioned test size or existing fixtures, and the word "minimal" was in all three author briefs and in none of the review briefs. The 4 December verdict was headed "Confirmed Regressions & Bugs (Must Fix Before Opening PR)", and each item ended in "Fix:". So the patch grew from +180 lines on 2 December, before its first review, to +413 on 3 December, +505 on 4 December and +598 on 11 December. Two pieces of the patch existed only to answer the reviewers' scenarios: the duplicated "no file on disk" branch and the guards for a closed event loop. Our standing rule "Adversarially challenge EVERY claim and patch" outweighed the single word "minimal".

2. The fix was built symptom by symptom, and the briefs prescribed the design.

   The first brief, on 1 December, already said to patch the load and clone methods. The 3 December brief said: "if the VM's `firewall.xml` exists on disk and contains `expire=`, load/resync ... WITHOUT touching or creating `firewall.xml` for VMs without `expire=` rules". That is the pre-check Marek called "excessive micro-optimization". No step wrote down which function owns the timer. So the code landed in seven places: the load, clone and save methods, the callback and three teardown hooks.

3. We pushed all seven versions without first reviewing the exact code we pushed.

   Each review looked at the version before the rewrite it caused. On 4 December the verdict on commit `c0dfd035` arrived at 16:47:22, the branch was reset and rewritten at 16:47:54, and the PR opened at 16:54 with a different commit. That evening the role-play reviewer wrote the replacement itself, and the orchestrating session pushed that file 13 minutes later without changing a line. On 10 December an audit read v4 and found a defect, and the fix went out unreviewed as v5, the version Marek read. The two reviews that did look at a pushed version each produced the next one. Neither asked whether the shape was the simplest.

4. Tests were sized by coverage and by findings, not by behaviour.

   The rules required a test that fails without each fix. From the evening of 4 December the skill also asked for "in-process Codecov coverage". So every defensive branch got a test: a closed loop, a missing loop, malformed XML, an error in the event and an error in `save()`. Three of the new tests ran on a new 64-line store fixture instead of `TestVM` from the same module, and none of the new tests used `TestQubesDB` from the repository.

5. The comment-watching session wrote v6 alone, within minutes of Marek's review, after a compaction had dropped its maintainer-review skill.

   Marek's review came at 19:15:58. The session woke at 19:17:02 while it was debugging another PR, edited at 19:23:34 and loaded its maintainer-review and writing skills again at 19:29:08. It committed at 19:29:30 and pushed at 19:30:29, and its notes called the result a "remarkably clean diff". After the second comment (19:37:26) its notes took the comment as praise for the refactor, and it pushed at 19:43:28. The revisions of 11 December added a second earliest-expiry function and edited Marek's own 2018 test. After its last compaction, the session worked from a summary that listed "Auto-reply on clear technical questions" as a requirement. It said nothing about code quality.

6. The "maintainer's view" was simulated by the model that wrote the code, and its guesses went in as requirements.

   The 4 December evening brief said "Roleplay as `@marmarek` and `@HW42`". The simulation proposed scanning the bytes of `firewall.xml` before loading it, matching the pre-check described in cause 2, and v3 shipped it. The orchestrating session then recorded that it was "addressing every anticipated comment" from the two maintainers. A week later Marek called that hunk "excessive micro-optimization".

7. Orchestrating sessions wrote the code.

   Our rules named a model for implementation, but under the heading "Subagent Model Routing", so a session that patched by itself never met that rule. These sessions patched with whatever model they ran on, through search-and-replace scripts sent over ssh, and judged the result as a diff. The 2 December task session ran on the implementation model, and the one version it wrote grew the same way under the same reviews, although its report said it wasn't ready. For that reason the study gives the review process more weight than the model. The transcripts add two things about the orchestrating sessions: praise of their own diff before any check, and a critique read as approval.

<details>
<summary>Eight possible causes the study tested, and its verdict on each</summary>

| Possible cause | Verdict |
|---|---|
| Patching each symptom instead of the one owner of the state | Confirmed (cause 2) |
| Tests written by copy-paste | Partly. 20.5% of the test lines in v7 were copied blocks, but size-matched maintainer PRs have 56.6%. The volume differs (cause 4) |
| Rules that reward minimal diffs or forbid refactoring | Rejected. "Minimal" was in the rules but nothing checked it, and no rule against refactoring existed then |
| Rules that reward exhaustive coverage | Confirmed. A failing test per fix, Codecov patch coverage, and "Adversarially challenge EVERY claim and patch" |
| Reviews that judge behaviour and prose, not the shape of the code | Confirmed (causes 1 and 3) |
| Revisions pushed minutes after a review | Confirmed. 14.5 and 6 minutes here. Across our PRs, 10 of 20 pushes after a review came within 30 minutes |
| The models' own tendencies | Contributing, not primary (cause 7) |
| A refusal fallback or a model switch in the middle of a task | Rejected for the steps that wrote v1 to v7. The refusal fallback was added on 13 December. Provider errors did remove two reviews |

</details>

## Did the sessions forget their rules?

Once, in part. Long sessions are compacted from time to time: their context is replaced by a summary to save space. On 11 December a compaction at 19:00 UTC dropped the maintainer-review skill from the comment-watching session. The session loaded it again at 19:29:08, after the revision was written and 22 seconds before the commit. Our rules tied that skill to writing a public post, so by design it was loaded after the code was finished. The rule against instant replies was in the session's prompt, but it said "do not fire instant replies minutes after a long human comment". v7 and its reply came 6 minutes after a one-line comment, which that wording didn't cover.

On 4 December the session that opened the PR compacted too, but it loaded the skill again in the same second. There nothing was forgotten: "minimal" lost to the louder rule to challenge every patch, and the session read "focus on reviewability", a request from the audit's owner, as lint and merge cleanliness.

For the other steps no rule covered the problem yet. Our rules started to cover over-engineering, a separate reviewer and a wait of one day before a revision only on 12 December, after comments from maintainers on other PRs. By the end of the study, nobody had checked v7 against them. The audit's owner dropped the waiting rule again on 14 December.

A related failure did more damage than forgetting. Two of the eight reviews ran on a different model family from the other six, and both ended in provider errors: on 2 December at 16:00, and on 3 December at 17:22 and 17:27. Neither returned anything. Our rule "A model refusal is not verification" names refusals, not errors, and nothing ran the lost reviews again.

Long context was present too. Code was written with 131K to 747K tokens in context, against about 5K tokens of rules. But no rule covered duplication, so distance from a rule can't explain it.

<details>
<summary>Step by step: which rule existed, and whether it was followed</summary>

"Case A" means a rule that would have helped was in the prompt or the rules and wasn't followed, because it was lost, outranked or worded too loosely. "Case B" means no rule covered it. The rule files in force at each step were rebuilt from the session records.

1. Patches before the PR, 1-3 December. Each author brief said "clean, minimal", "single-concern" or "narrowly scoped, reviewable", and nothing about duplication, helpers or test size. The review briefs left "minimal" out, and the briefs themselves prescribed the design symptom by symptom. Case A for "minimal", case B for the rest.
2. v1, 4 December. The workspace rules in the system prompt (9.4 KB) said "Every patch must be minimal ... pre-fix failing -> post-fix passing". The skill (15 KB) said "touch only one logical problem". The compaction summary quoted the audit's owner: "focus on reviewability to ease the load on maintainers". The session compacted at 15:51:19 from about 890K tokens and loaded the skill again in the same second. "Reviewability" was read as what tools can confirm (disjoint files, black, pylint 10/10, mypy), and "minimal" lost to "Adversarially challenge EVERY claim and patch". The fixes from the review were applied in 3 minutes. Case A by conflict and by reading, not by forgetting. Case B for duplication, test size and a second review.
3. v3, 4 December. The same rules applied. The simulated review decided, and its diff was pushed as written. Case B.
4. v5, 10 December. The same rules, plus the audit owner's "check and fix stuff on all" and "I think there is defects you didnt look at them all", with about 433K tokens in context. The defect fix was added on top. Case B.
5. v6, 11 December at 19:30. The system prompt (20 KB) said "Every patch must be minimal" and "do not fire instant replies minutes after a long human comment". The skill (35 KB) said "prefer the smallest single-pass C/Python invariant ... with zero dead defensive branches". The skill was loaded at 07:34, dropped by the 19:00 compaction (which kept the context from 18:52:31) and loaded again at 19:29:08. The revision added 55 lines and was pushed 14.5 minutes after the review. Case A: the skill was out of context while the code was written, "instant replies" was worded for long comments, and the summary's "Auto-reply" outranked both. Case B: no rule asked to wait before a revision, to have a revision reviewed, or to avoid duplication.
6. v7, 11 December at 19:43. The skill had been in context since 19:29 ("Do not fire 1-minute instant replies after long human comments"). The push came 6 minutes after a one-line comment, which that wording didn't cover. Case A.
7. Description edits, 12 and 14 December. The 12 December rules required a Tested section and full traces, and the 14 December rules required security grounds in the first lines. A 250-word budget came later on 14 December, and the audit's owner dropped it the same day. The visible text grew from 140 to 368 to 448 words. Case A, because newer rules added text and nothing checked the total again. Case B before 14 December.
8. After 12 December. The missing rules existed by then: a separate reviewer and a maintainer-view pre-review from 12 December, and the code-quality skill from 14 December, which cites #999. Nobody checked #999 against them before the study. The live proof tested behaviour, two edits judged prose, and a sweep noted that the review points were "in the head". New rules reached new work only.

</details>

## Is this in our other PRs?

The study compared our 15 largest open Qubes OS PRs on 14 December with 15 merged maintainer PRs, 13 of them from the same repository. For each of ours it took the nearest of three candidates in added code lines, and some pairs still differ a lot in size.

| Measure | Ours | Maintainers |
|---|---|---|
| Added code lines: fix / tests | 3,118 / 3,466 | 2,607 / 1,226 |
| PRs that add tests | 12 of 15 | 7 of 15 |
| More than 3 test code lines per fix code line | 5 of 12 with both | 2 of 6 with both |
| Copied lines, all code | 8.1% | 25.0% |
| Copied lines, test code | 13.6% | 56.6% |
| PR text over 250 visible words, or with headings | 15 of 15 | 0 of 15 |
| First sentence names code | 13 of 15 | 2 of 15 |

In this sample, copy-paste doesn't set our PRs apart. At every block size tested, a smaller share of our added code lines sat in copied blocks than in the maintainers' PRs, and the 16.3% of v7 is below the maintainer median of 18.3%. The detector found copied test code in #999 but missed the duplicated firewall logic Marek flagged, which such a tool can't see.

People other than us left 54 comments on 30 of our PRs. The study sorted those that object to something into six groups, and only one comment names duplication, the one on #999:

| What the comments object to | Comments | PRs |
|---|---|---|
| Another design is preferred | 8 | 7 |
| More than the problem needs | 3 | 2 |
| Text written by AI, hard to read | 3 | 3 |
| Test it on a real system, or it broke something | 3 | 2 |
| Split or restructure the commits | 2 | 2 |
| Duplication | 1 | 1 |

Volume sets our PRs apart. Our 15 add tests in 12 cases and 3,466 test code lines in all, while the maintainers' 15 add tests in 7 cases and 1,226 lines. Our PRs are also larger. In these repositories, merged maintainer PRs have per-repository medians of 4 to 24 added lines. Our 122 open PRs have a median of 58 and a mean of 141. The descriptions of our 15 have a median of 441 visible words, against 21 for the maintainers' 15.

We also revise fast. The study found 20 cases where a person reviewed or commented on one of our PRs and we later force-pushed. Eight of those pushes came within 15 minutes, 10 within 30 and 14 within 2 hours.

<details>
<summary>The 30 PRs compared, with code lines (fix / tests) and copied lines</summary>

Each of our PRs is followed by the maintainer PR it was matched with.

| PR | Fix / tests | Copied |
|---|---|---|
| ours: [core-agent-linux#703][o703] | 1042 / 459 | 5.0% |
| piotrbartman: [core-agent-linux#634][m634] | 128 / 0 | 0.0% |
| ours: [core-admin#1006][o1006] | 139 / 745 | 21.4% |
| ben-grande: [core-admin#827][m827] | 382 / 403 | 42.7% |
| ours: [core-admin#1011][o1011] | 288 / 498 | 9.4% |
| ben-grande: [core-admin#819][m819] | 422 / 4 | 14.8% |
| ours: [core-agent-linux#712][o712] | 450 / 0 | 1.8% |
| piotrbartman: [core-agent-linux#576][m576] | 46 / 0 | 21.7% |
| ours: [core-admin#999][o999] | 87 / 331 | 16.3% |
| ben-grande: [core-admin#919][m919] | 17 / 202 | 55.3% |
| ours: [core-qubesdb#89][o89] | 131 / 268 | 10.5% |
| DemiMarie: [core-qubesdb#44][m44] | 122 / 0 | 0.0% |
| ours: [linux-utils#156][o156] | 361 / 0 | 0.0% |
| marmarek: [linux-utils#90][m90] | 344 / 0 | 18.3% |
| ours: [gui-agent-linux#280][o280] | 2 / 314 | 0.0% |
| fepitre: [gui-agent-linux#267][m267] | 272 / 0 | 2.9% |
| ours: [gui-daemon#197][o197] | 24 / 253 | 3.6% |
| HW42: [gui-daemon#21][m21] | 280 / 0 | 10.0% |
| ours: [split-gpg2#43][o43] | 72 / 230 | 4.0% |
| marmarek: [split-gpg2#34][m34] | 0 / 267 | 39.7% |
| ours: [rust-vmm#1][o1] | 215 / 0 | 0.0% |
| DemiMarie: [core-qrexec#138][m138] | 113 / 111 | 25.4% |
| ours: [core-agent-linux#704][o704] | 135 / 80 | 7.0% |
| fepitre: [gui-daemon#180][m180] | 222 / 0 | 20.3% |
| ours: [core-qrexec#262][o262] | 55 / 79 | 19.4% |
| marmarek: [core-qrexec#130][m130] | 26 / 136 | 70.4% |
| ours: [manager#484][o484] | 68 / 121 | 8.5% |
| fepitre: [manager#477][m477] | 49 / 103 | 0.0% |
| ours: [core-admin-linux#254][o254] | 49 / 88 | 0.0% |
| piotrbartman: [core-admin-linux#111][m111] | 184 / 0 | 4.3% |

A code line is an added line that carries code: the detector drops blank lines, comments, imports and trivial lines such as `else:`. A test line is one in a test directory or a test file such as `test_*.py`, and [`dupdetect.py`](../skills/qubes-description-quality/tools/dupdetect.py) holds the exact rules. The matched maintainer PRs are among those authors' largest changes: features, test suites and build ports. The typical merged maintainer PR in these repositories is far smaller.

</details>

## What we changed

The rules every session loads changed on 14 December. Each change below answers one of the causes above, and the links go to the rule text as published in this repository.

| What changed | Rule |
|---|---|
| The last review of a patch comes from another model family than the one that actually wrote the code. Its reviewer may only ask for removals, and answers five questions: the smallest change, the owner of the state and every place that duplicates it, existing helpers, what to delete, and changes beyond the bug. | [Code quality C5.5][cq-c5] |
| Only the exact tree that passed that review is pushed. Any later edit needs a new review, and a diff written by a reviewer is new code that goes back to an implementation session. | [Code quality C5.4][cq-c5] |
| Orchestrating, comment-watching and posting sessions never write code or revisions. They queue the item for a separate implementation session. | [Global rules][global] |
| A review that ended in an error, a refusal, a timeout or an empty answer counts as not done. | [Global rules][global] |
| Before coding, the author names the function that owns the state and the helpers that already do part of the job. The author's notes record how often each repeated expression appears before and after the change. | [Code quality C1.2][cq-c1], [C3.7][cq-c3] |
| When a review tries to break the patch, each finding gets one of four decisions. Fix it where the state lives. Add a branch only for a failure reproduced on the built package. Track a flaw that is also on `main` as its own item, and reject a case that only a mock or a hypothetical caller reaches. A review round may not grow the diff without a reproduced failure. | [Code quality C3.8][cq-c3] |
| Tests go into the module's existing fixtures, one per behaviour. Once the added tests pass 60 code lines, a ratio above 3 test lines per added line of fix is a warning. Above 120 test lines that ratio is a failure, unless a maintainer asked for more tests. | [Code quality C4.3][cq-c4] |
| A maintainer's preference counts only with a link to something they wrote. Role-played reviews produce no requirements. | [Code quality C1.3][cq-c1] |
| A revision does what the maintainer asked and only that. A revision that answers "too much" must not grow. | [Code quality C6.3, C6.4][cq-c6] |
| The description is written after that last code review, from the final diff, and written again instead of extended after any change. A reply to a review is one or two sentences. | [Description quality D1.1][dq-d1], [D2.9][dq-d2], [D5.2][dq-d5] |
| Sessions load their skills again after a compaction, before the next edit. Implementation sessions edit files in a checkout instead of using replace scripts, and read every touched function in full after the last edit. Briefs describe the problem, not the patch. | The task-session header in [`ops/tools`][tools] |
| When a rule changes, our open items are checked against it within 48 hours. | [Global rules][global] |
| The style checker warns on copied blocks and repeated statements in a branch, using the study's clone detector. | [Checker tools][checker] |

On the same day the audit's owner added two more rules that bear on this case. One bars the model family that wrote v1 to v7 from writing what we submit or publish for users:

> Gemini models may analyse, review, verify, judge and critique, and write code and internal docs for that work, but never code or prose that is submitted and never user-facing docs ...

The other requires every patch, PR, issue, comment and mail to be planned first and critiqued by models of other families before it is posted. Both rules are in the [global rules][global].

### Proposals we didn't adopt

The study also proposed a fixed 24-hour wait after every review and a hard 250-word limit for descriptions. The audit's owner turned both down on 14 December, and neither is in the rules now.

Against the wait, they wrote "no need for arbitrary delays like 24h for anything". So a revision goes out once the maintainer-view review, the critique by other models and the new proof are done ([C6.2][cq-c6]).

Against the word limit, they wrote "word count not a very good way to judge text", and "it should be judged in linguistic terms". So descriptions are now checked sentence by sentence ([D0][dq-d0]).

## Limits of this study

The clone detector is line-based, with literals normalised. It sees copied blocks, not the same logic written differently, which is the main complaint about v5. The comparison PRs are matched on size, so they are among the maintainers' largest changes, and a typical maintainer fix is far smaller.

The study's records don't say which model ran the study itself. The study didn't look up the model of one review sweep, and it didn't read the first audit sessions of 29 November to 1 December, where the finding itself came from. The study ended before v8, so none of its numbers describe v8. The remarks on the models are observations from these transcripts, not a comparison of models.

[c5e89]: https://github.com/QubesOS/qubes-core-admin/commit/5e89b23288b9c2cfce0ee2948e019b98483c98e8
[c340b]: https://github.com/QubesOS/qubes-core-admin/commit/340b8dbfe22f3d9938c3ad305bee77632b58be5b
[cq-c1]: ../skills/qubes-code-quality/SKILL.md#2-understand-before-coding-c1
[cq-c3]: ../skills/qubes-code-quality/SKILL.md#4-size-and-shape-c3
[cq-c4]: ../skills/qubes-code-quality/SKILL.md#5-tests-and-proof-c4
[cq-c5]: ../skills/qubes-code-quality/SKILL.md#6-commits-signing-identity-c5
[cq-c6]: ../skills/qubes-code-quality/SKILL.md#7-review-and-revisions-c6
[dq-d0]: ../skills/qubes-description-quality/SKILL.md#0a-linguistic-checks-d0
[dq-d1]: ../skills/qubes-description-quality/SKILL.md#1-the-filter-facts-placed-then-written-d1
[dq-d2]: ../skills/qubes-description-quality/SKILL.md#2-pull-request-descriptions-d2
[dq-d5]: ../skills/qubes-description-quality/SKILL.md#5-replies-review-answers-cover-letters-d5
[global]: ../ops/agents/global-AGENTS.md
[tools]: ../ops/tools/
[checker]: ../skills/qubes-description-quality/tools/README.md
[o703]: https://github.com/QubesOS/qubes-core-agent-linux/pull/703
[m634]: https://github.com/QubesOS/qubes-core-agent-linux/pull/634
[o1006]: https://github.com/QubesOS/qubes-core-admin/pull/1006
[m827]: https://github.com/QubesOS/qubes-core-admin/pull/827
[o1011]: https://github.com/QubesOS/qubes-core-admin/pull/1011
[m819]: https://github.com/QubesOS/qubes-core-admin/pull/819
[o712]: https://github.com/QubesOS/qubes-core-agent-linux/pull/712
[m576]: https://github.com/QubesOS/qubes-core-agent-linux/pull/576
[o999]: https://github.com/QubesOS/qubes-core-admin/pull/999
[m919]: https://github.com/QubesOS/qubes-core-admin/pull/919
[o89]: https://github.com/QubesOS/qubes-core-qubesdb/pull/89
[m44]: https://github.com/QubesOS/qubes-core-qubesdb/pull/44
[o156]: https://github.com/QubesOS/qubes-linux-utils/pull/156
[m90]: https://github.com/QubesOS/qubes-linux-utils/pull/90
[o280]: https://github.com/QubesOS/qubes-gui-agent-linux/pull/280
[m267]: https://github.com/QubesOS/qubes-gui-agent-linux/pull/267
[o197]: https://github.com/QubesOS/qubes-gui-daemon/pull/197
[m21]: https://github.com/QubesOS/qubes-gui-daemon/pull/21
[o43]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43
[m34]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/34
[o1]: https://github.com/QubesOS/rust-vmm/pull/1
[m138]: https://github.com/QubesOS/qubes-core-qrexec/pull/138
[o704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[m180]: https://github.com/QubesOS/qubes-gui-daemon/pull/180
[o262]: https://github.com/QubesOS/qubes-core-qrexec/pull/262
[m130]: https://github.com/QubesOS/qubes-core-qrexec/pull/130
[o484]: https://github.com/QubesOS/qubes-manager/pull/484
[m477]: https://github.com/QubesOS/qubes-manager/pull/477
[o254]: https://github.com/QubesOS/qubes-core-admin-linux/pull/254
[m111]: https://github.com/QubesOS/qubes-core-admin-linux/pull/111

Models used: study by an unrecorded model, text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
