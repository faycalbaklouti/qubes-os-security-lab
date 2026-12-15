# DUP-999-ROOTCAUSE: why QubesOS/qubes-core-admin#999 has the duplication Marek named

Read-only investigation, 14 Dec 2026. Nothing was posted, pushed or mailed. Sources: the GitHub API (all seven heads of the PR), both OpenCode databases (the 1-8 Dec backup and the 9-12 Dec one, opened read-only), the lab host's lane dirs, and the rewrite lane's list (`data/REV-999-DEDUP-DUPLICATION.md`, reused as the brief asked). Every number comes from the scripts and files in `data/`.

## Short answer

The duplication is of two kinds. In the head Marek reviewed on 11 Dec, the timer callback repeated the "drop expired rules" logic that `save()` already has, twice inside one function, and looped over the rule list in six places. In the current head most of that is gone, but two functions still compute the earliest expiry, the callback still redoes part of `save()`, one timer is cancelled from five places, and the 453 added test lines build the same scaffolding three times. The PR adds 589 lines to repair one gap in a feature the maintainer wrote in 44.

No head was written by an implementation lane. Orchestrator sessions wrote six of the seven and pushed all of them: Gemini 4 Carbon (high) for the four heads of 4-7 Dec, Gemini 4 Neon (xhigh) for the three of 10-11 Dec. Eight review sessions were started on the fix before Marek saw it. The two on another model family (Fable 5.2) died of provider errors and delivered nothing. The six that finished were all Gemini: four were asked only to break the patch, one passed it inside a table of 80 patches, and one role-played the maintainers and wrote a replacement diff, which was pushed unchanged as the third head. No head was reviewed before it was pushed.

The forgotten-instructions hypothesis holds for one step, in part. On 11 Dec a compaction at 19:00 UTC dropped the maintainer-review skill from the context; the session reloaded it at 19:29:08, after the revision was written and 22 seconds before it was committed. For the other steps no rule covered the problem yet (case B): the rules on over-engineering, a separate reviewer and waiting a day were all written on 12 Dec, after maintainers' complaints about other PRs. A related failure did more damage than forgetting: both reviews routed to a second model family died of provider errors, so every review this patch got came from the Gemini models that also wrote it.

Across our other PRs the measurable pattern is not copy-paste: we have less of it than maintainers' own PRs of the same size. It is the amount of test code, PR size, descriptions over budget, and revisions pushed minutes after a review.

## 1. What is duplicated

### 1.1 The head Marek reviewed (v5, `30326076`, pushed 10 Dec 13:58)

His comment: "This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`. And the fragment below duplicates it even more."

| What | Where in `qubes/firewall.py` at `30326076` |
|---|---|
| The same fragment (`if not any(expired): return`, then a comprehension keeping the unexpired rules) written twice, once per branch of "file exists" | `_expire_rules()` 526-530 and 535-539 |
| The "is this rule expired" test written six times in three functions; `main` has it once in this code | 526, 529, 535, 538 (`_expire_rules`), 565 (`_schedule_expire`), 598 (`save`) |
| Six loops over `self.rules` in the expiry code where `main` has one; a timer run re-parses the file and then walks the list four times | 526, 529, 535, 538, 564, 597 |
| `save()` already skips expired rules while writing; the callback filtered them first and then called `save()` | 528-533 against 597-599 |
| "Does firewall.xml exist" asked twice here and again in `net.py`, which also scans the file's bytes before parsing it | 489, 524; `qubes/vm/mix/net.py` 790, 795 |

A line-based clone detector reports 0 copied non-test lines at v5: the copies are three code lines long or written differently each time. Section 4 depends on this.

### 1.2 The current head (v7, `cbb0d313`, pushed 11 Dec 19:43)

The two revisions of 11 Dec removed the repeated filter and the byte scan. What remains (the rewrite lane lists nine items with line numbers; these are the ones I checked against the files):

| What | Where at `cbb0d313` |
|---|---|
| Two implementations of "earliest expiry"; `load()` and `clone()` use one, `save()` the other | `firewall.py` 517-522 and 534-544 |
| The expiry test written inline (`rule.expire.datetime <= now`) beside the `Expire.expired` property, which the PR also changed from `<` to `<=` | 537 and 244 |
| The timer callback redoes `save()`'s job: it drops rules, then calls `save()` or fires the event itself, then re-arms the timer `save()` also re-arms | 550-584 against 610-641 |
| `load()` split in two so the callback can re-read the file, which then needs a "has file" branch | 486-508, 558-570 |
| One timer handle cancelled from five places; `vm in app.domains` checked twice | `firewall.py` 552, 588 (the method is 604-608); `net.py` 803, 807; `app.py` 1995-1996; guards at 553 and 583 |
| The same four-exception `except` with a warning, in two files | `firewall.py` 571-581, `net.py` 788-798 |
| Tests: a new class with its own 64-line store setup and 38-line mock helper; the QubesDB spy is built three times, the patch stack entered three times, the clock mocked in three tests | `qubes/tests/firewall.py` 638-701, 732-769; spy 777, 818, 945; stack 784, 825, 950; clock 829, 879, 1058 |
| Fixtures the repository already has were not used | `qubes/tests/vm/qubesvm.py:106` (`TestQubesDB`, a recording fake QubesDB), `qubes/tests/app.py:651` (store setup) |

### 1.3 Measured, head by head (`data/pr999_heads.csv`)

"Copied" means an added code line inside a block of 4 or more consecutive code lines that occurs twice in the files after the change (`data/dupdetect.py`). The last two columns are counted in the expiry functions plus `save()`; on `main` both are 1.

| Head | Pushed (UTC) | +/- | Code lines added (non-test / test) | Copied lines | Largest copied block | Expiry test written | Loops over the rules |
|---|---|---|---|---|---|---|---|
| v1 `faa65c9d` | 4 Dec 16:54 | +505/-22 | 84 / 276 | 96 (26.7%) | 20 | 4 | 4 |
| v2 `70277d14` | 4 Dec 18:46 | +505/-22 | same tree, now signed | | | | |
| v3 `7d584197` | 4 Dec 22:11 | +486/-24 | 76 / 271 | 60 (17.3%) | 13 | 6 | 6 |
| v4 `bf09b2a9` | 7 Dec 23:24 | +493/-24 | 77 / 273 | 60 (17.1%) | 13 | 6 | 6 |
| v5 `30326076` | 10 Dec 13:58 | +543/-24 | 76 / 301 | 60 (15.9%) | 13 | 6 | 6 |
| v6 `a9100f49` | 11 Dec 19:30 | +598/-26 | 93 / 330 | 68 (16.1%) | 16 | 1 | 3 |
| v7 `cbb0d313` | 11 Dec 19:43 | +589/-26 | 87 / 331 | 68 (16.3%) | 16 | 1 | 3 |

All copied lines are in tests except 8 at v3 and v4. At v7 there are 10 copied blocks; the largest is `tests/firewall.py` 815-832, a copy of 774-788. The answer to "duplicates code" (v5 to v6) made the PR 55 lines longer. Tests outweigh the fix 3.8 to 1 (331 to 87 code lines), and 22 added test lines reach into private names such as `_expire_timer`.

### 1.4 Against the maintainer's own change of the same purpose

Marek wrote the current expiry timer in 2018 in two commits: `5e89b232` (+22/-10, all additions in `firewall.py`, replacing a systemd timer) and `340b8dbf` (+22, one test added to the existing `TC_10_Firewall` class). That is +44/-10 for the whole feature. #999 repairs one gap in it (nothing arms the timer on `load()` and `clone()`) with +589/-26: 13 times the size of the feature, with 453 added test lines against 22. The rewrite lane states what the fix needs in one sentence: "one shared scheduling helper called from `load()`, `clone()` and `save()`, plus loading the firewall on `domain-load`".

## 2. Provenance: who wrote and who checked each step

Session titles are OpenCode's; IDs, message counts and compaction times are in `data/provenance.json`. "Root" means a top-level session that also orchestrated other work. Providers: the Gemini models ran through the `ai-gateway` route, Opus and Fable through `ai-gateway-anthropic` (the failed Fable reviews name the upstream provider "bedrock"), and the 2 Dec root through `ai-gateway-responses` (OpenAI).

| Step | Time (UTC) | Session or lane | Model | What it produced | What checked it |
|---|---|---|---|---|---|
| 0a | 1 Dec 21:17-21:51 | subagent "Generate and verify third-pass upstream patches" | Gemini 4 Neon xhigh | one core-admin patch for seven findings; the brief said "re-schedule `_expire_rules` in `Firewall.load()` and `Firewall.clone()`" | hostile audit on 2 Dec (Gemini 4 Carbon); patch withdrawn |
| 0b | 2 Dec 15:28-16:23 | subagent "Fix firewall expiry restart" (root on GPT-6-sol) | Opus 5.5 | first focused fix, +180/-7 (144 of it tests); +295/-58 more after review; its report: "still **not ready to submit**" | "Challenge expiry fix regressions" (Gemini 4 Carbon), told to find a counterexample: "DO NOT SUBMIT AS-IS". The Fable 5.2 review started beside it died of a provider error and delivered nothing |
| 0c | 3 Dec 00:44-05:10 | subagent "Wave 1 Core Python Patches" (root on Carbon) | Gemini 4 Carbon high, one compaction | tracker patch `49edce3`: 413 added lines, 5 tests; the brief prescribed the "contains `expire=`" pre-check | "Adversarial Review Wave 1 Python" (Carbon): blocked, three defects, fixed before export. Afterwards a Fable 5.2 review of 48 patches died of provider errors, and a Neon review of 80 patches gave this one "PASS" in a table row |
| 1 | 4 Dec 16:07-16:54 | root "QubesOS security PRs by HW42 and marmarek" | Gemini 4 Carbon high; compaction at 15:51 | rewrote the patch with a 15 KB inline replace script; after the review rewrote it again in 3 minutes; opened #999 (v1, unsigned) | subagent "Adversarial review PR #11319" (Carbon high), a four-point break list, on commit `c0dfd035`; the pushed `faa65c9d` was not reviewed |
| 2 | 4 Dec 18:46 | same root | Carbon high | v2: same tree, signed with a new key | signing bot |
| 3 | 4 Dec 20:32-22:11 | subagent "Poke core-admin PRs #999 & #1000", then the root | Carbon high (both) | the reviewer role-played Marek and HW42 and wrote a replacement diff (`pr-999-clean.diff`); the root pushed it as v3 13 minutes later, line for line (byte scan, `_load_rules` split, early-wakeup checks) | nothing: the reviewer was the author |
| 4 | 7 Dec 23:24 | same root | Carbon high | v4: rebase after upstream removed helpers | unit tests, pylint, mypy |
| 5 | 10 Dec 13:11-13:58 | root "GitHub comment monitor" and its audit subagent for PRs 00-11 | Gemini 4 Neon xhigh (both) | audit finding "drops expiration timers ... on error paths"; fix with `try/finally` and a new test; v5 | the audit itself (break list); the fix was not reviewed |
| 6 | 11 Dec 19:17-19:30 | same root, 17 min after a compaction | Neon xhigh | v6 (+55 lines), a 91-word reply, body edit | unit tests, black, pylint, mypy in a container; no reviewer, no live test |
| 7 | 11 Dec 19:37-19:43 | same root | Neon xhigh | v7, a one-sentence reply, body edit | same |
| 8 | 12 Dec 08:55-20:08 | lane L4-e2e-net | Opus 5.5 | live before/after proof of `cbb0d313` | behaviour only |
| 9 | 12 Dec 14:01, 20:17 | lane SFX, judge JQ22-L4 | Opus 5.5 | title suffix; body grown from 1,054 to 10,579 characters (tables, folds) | prose only ("Lead/Change fine") |
| 10 | 12-13 Dec | lane R1 (review sweep) | not looked up | note: "both points are in the head" | no code review |
| 11 | 14 Dec 04:37 | judge SEC-GROUNDS-20261214 | Opus 5.5 | three sentences of security grounds added to the body | prose only |
| 12 | 14 Dec 11:44 on | lane REV-999-DEDUP | Fable 5.2 | the duplication list; rewrite in progress | pending |

No step that wrote code saw a model switch, a refusal or a fallback: each window has one model, and its only errors are dropped connections (`data/provenance.json`). The provider errors hit the reviews instead (section 3.3).

## 3. Why it happened

### 3.1 Root causes, by contribution

1. Every review asked "can you break it", and each finding was answered with a branch and a test. Seven of the eight reviewer briefs ask only for defects: regressions, counterexamples, broken invariants (cause 6 covers the eighth). None mentions test size or existing fixtures, and the word "minimal" is in all three author briefs and in none of the eight (`data/review_briefs_vocabulary.json`). The 2 Dec author reported its work as a table headed "Finding | Real? | Fix | Test (fails when only that fix is undone)". The 4 Dec verdict was headed "Confirmed Regressions & Bugs (Must Fix Before Opening PR)", each item ending in "Fix:". The patch grew from +180 (2 Dec, before its first review) to +413 (3 Dec), +505 (4 Dec) and +598 (11 Dec). The duplicated "no file on disk" branch and the closed-event-loop guards exist to satisfy reviewer scenarios. The standing rule was "Adversarially challenge EVERY claim and patch" against the single word "minimal".

2. The fix was built symptom by symptom, and the briefs prescribed the design. The first brief (1 Dec) already said where to patch (`load()` and `clone()`). The 3 Dec brief said: "if the VM's `firewall.xml` exists on disk and contains `expire=`, load/resync ... WITHOUT touching or creating `firewall.xml` for VMs without `expire=` rules". That is the pre-check Marek called "excessive micro-optimization". No step wrote down which function owns the timer, so `load()`, `clone()`, `save()`, the callback and three teardown hooks each got their own code.

3. No head was reviewed before it went out. Each review looked at the version before the rewrite it caused. On 4 Dec the verdict on `c0dfd035` arrived at 16:47:22, the branch was reset and rewritten at 16:47:54, and the PR opened at 16:54 with a different commit. That evening the role-play reviewer wrote the replacement itself, and the root pushed that file 13 minutes later without a changed line (the added and removed lines of `pr-999-clean.diff` and of v3 are identical). On 10 Dec the audit read the head of 7 Dec, found a defect, and the fix went out unreviewed as the head Marek then read. The two reviews that did look at a pushed head (the role-play on v2, the audit on v4) each produced the next one, and neither asked "is this the simplest shape".

4. Tests were sized by coverage and by findings, not by behaviour. The rules required a failing-before test for each fix, and from the evening of 4 Dec the skill added "in-process Codecov coverage", so every defensive branch got a case: closed loop, missing loop, malformed XML, an error in the event, an error in `save()`. The first three tests run on a new 64-line store fixture instead of the module's `TestVM`, and none uses the repository's `TestQubesDB`. No brief or review mentions test size or fixture reuse.

5. After the real review, the monitoring session revised alone, within minutes, with the quality skill out of context. Marek's review came at 19:15:58. The session woke at 19:17:02 while debugging another PR in the same turns, edited at 19:23:34, loaded the two skills at 19:29:08, committed at 19:29:30 and pushed at 19:30:29. Its notes read "remarkably clean diff". After the second comment (19:37:26) it wrote "I just realized Marmarek loves our firewall refactor" and pushed at 19:43:28. The revision added a second earliest-expiry function and edited the maintainer's own 2018 test. The compaction summary it worked from listed "Auto-reply on clear technical questions" as a requirement, kept the skill's file path but none of its text, and said nothing about code quality.

6. The "maintainer's view" was simulated by the model that wrote the code, and its guesses went in as requirements. The 4 Dec evening brief said "Roleplay as `@marmarek` and `@HW42`". The simulation proposed the byte scan, and the root recorded "addressing every anticipated comment from `@marmarek` and `@HW42`". The real Marek rejected that hunk a week later.

7. Orchestrators wrote the code. The routing rule "`anthropic/claude-opus-5-5` (`unspecified-high`) — implementation, patching, and verification" was in AGENTS.md on 4 and 11 Dec, but under "Subagent Model Routing", and the roots patched directly with whatever model the session was on, through search-and-replace scripts sent over ssh, and judged the result as a diff. The one Opus-written version (2 Dec) grew the same way under the same reviews, although it said it wasn't ready. So the process outweighs the model; what the transcripts add about the Gemini sessions is praise of their own diff before any check, and a critique read as approval.

### 3.2 The candidates in the brief

| Candidate | Verdict |
|---|---|
| Patching each symptom instead of the one owner of the state | Confirmed (cause 2) |
| Tests written by copy-paste | Partly: 20.5% of #999's test lines are copied blocks, but size-matched maintainer PRs have 56.6%. Volume is what differs (cause 4) |
| Instructions rewarding minimal diffs or "don't refactor" | Rejected: "minimal" was there and unchecked; no "don't refactor" rule existed at the time |
| Instructions rewarding exhaustive coverage | Confirmed: a failing-before test per fix, Codecov patch coverage, "Adversarially challenge EVERY claim and patch" |
| Reviews judging behaviour and prose, not code shape | Confirmed (causes 1 and 3; steps 8-11 too) |
| Revisions pushed minutes after a review | Confirmed: 14.5 and 6 minutes here, 10 of 20 across our PRs (section 4) |
| Tendencies of the models | Contributing, not primary (cause 7) |
| Refusal fallback or model switch mid-task | Rejected for the code steps: none in any window; the fallback extension dates from 13 Dec. Provider errors did remove two reviews (section 3.3) |

### 3.3 The forgotten-instructions hypothesis, step by step

Case A: a rule that would have helped was in the session's prompt or rules and was not followed. Case B: no rule covered it. The instruction files in force at each step were rebuilt from the databases (`data/rules_in_force.json`).

| Step | Rules that could have helped, and where they were | Followed? | Case |
|---|---|---|---|
| 0a-0c (1-3 Dec) | "clean, minimal", "single-concern", "narrowly scoped, reviewable" in each author brief. Nothing on duplication, helpers or test size | Unchecked: the reviewer briefs left "minimal" out, and the briefs themselves prescribed the per-symptom design | A for "minimal" (dropped from the subagent prompts that checked the work), B for the rest |
| 1 (v1, 4 Dec) | AGENTS.md, 9.4 KB, in the system prompt: "Every patch must be minimal ... pre-fix failing -> post-fix passing". The skill (15 KB) said "touch only one logical problem". The compaction summary quoted the user: "focus on reviewability to ease the load on maintainers". The session compacted at 15:51:19 from about 890K tokens and reloaded the skill in the same second | No. "Reviewability" was read as what tools can confirm (disjoint files, black, pylint 10/10, mypy), and "minimal" lost to "Adversarially challenge EVERY claim and patch": the review's fixes were applied in 3 minutes | A by conflict and by reading, not by forgetting; B for duplication, test size and re-review |
| 3 (v3) | same | The simulated review decided, and its diff was pushed as written | B |
| 5 (v5, 10 Dec) | same, plus the user's "check and fix stuff on all" and "I think there is defects you didnt look at them all"; context about 433K tokens | The defect fix was added on top | B |
| 6 (v6, 11 Dec 19:30) | System prompt (20 KB): "Every patch must be minimal"; "do not fire instant replies minutes after a long human comment". Skill (35 KB): "prefer the smallest single-pass C/Python invariant ... with zero dead defensive branches". The skill was loaded at 07:34, dropped by the 19:00 compaction (kept from 18:52:31) and reloaded at 19:29:08 | No: +55 lines, pushed 14.5 minutes after the review | A: the skill was out of context while the code was written; "instant replies" was worded for replies to long comments; the summary's "Auto-reply" outranked both. B: no rule to wait before a revision, to have a revision reviewed, or against duplication |
| 7 (v7, 19:43) | Skill in context since 19:29 ("Do not fire 1-minute instant replies after long human comments") | Pushed 6 minutes after a one-line comment; the wording was not violated | A: the rule's wording did not cover the case |
| 9, 11 (prose) | 12 Dec rules required a Tested section and full traces; 14 Dec required security grounds in the first lines. The 250-word budget arrived on 14 Dec, later | Body went from 140 to 368 to 448 visible words, with 2 headings and 5 table rows | A: newer rules added text and nothing re-checked the total; B before 14 Dec |
| After 12 Dec | The missing rules now exist (separate reviewer and maintainer-view pre-review, 12 Dec; the code-quality skill, 14 Dec, which cites #999) | #999 was never re-checked against them: step 8 proved behaviour, 9 and 11 judged prose, 10 noted the review points were "in the head" | Process gap: new rules reached new work only |

One more failure of the same family, which the hypothesis did not name: the reviews, not the authors, lost their second model. Both reviews routed to Fable 5.2 ended with `Upstream provider "bedrock" is currently unavailable` (2 Dec 16:00, 3 Dec 17:22 and 17:27) and returned nothing. The roots saw the error state; on 2 Dec the Gemini review alone decided, and on 3 Dec a Gemini review of 80 patches was started instead and gave this patch one table row. The rule "A model refusal is not verification" was in AGENTS.md, but it names refusals, not errors, and nothing re-ran the lost reviews. So every review that reached this patch came from Gemini models, and from 3 Dec on so did every version of the code.

So context loss is real but narrow. Compaction removed loaded skill text once at the moment it mattered (11 Dec), and a skill that the rules tie to "before writing a public post" is by design loaded after the code is finished. Long context was present (code was written with 131K to 747K tokens in context; the rules are about 5K), but since no rule covered duplication, distance from a rule cannot explain it. The larger share is case B plus rules that lost to a louder one.

## 4. Scope: is this in our other open PRs?

Method: our 15 largest open QubesOS PRs against 15 merged maintainer PRs from the same repositories, matched on added code lines (three candidates per PR, closest kept; `data/prs_selected.json`, `data/prs_15v15.csv`).

| | Ours (15) | Maintainers (15) |
|---|---|---|
| Added code lines, total (non-test / test) | 3,118 / 3,466 | 2,607 / 1,226 |
| PRs that add tests | 12 | 7 |
| Test code lines per non-test code line, median (pooled) | 1.8 (1.11) | 0.0 (0.47) |
| The same, only for PRs that have both code and tests | 1.9 (12 PRs, 5 above 3) | 1.6 (6 PRs, 2 above 3) |
| Copied lines, blocks of 4+, pooled (median per PR) | 8.1% (5.0%) | 25.0% (18.3%) |
| Copied lines in test code, pooled | 13.6% | 56.6% |
| Copied lines in non-test code, pooled | 2.0% | 10.1% |
| Same statement of 30+ characters written again, non-test, pooled | 16.3% | 24.5% |
| Added non-test lines that open a branch (`if`, `except`, `case`), pooled | 11.4% | 15.5% |
| Description over 250 visible words or with headings | 15 of 15 | 0 of 15 |
| First sentence of the description names code (backticks, a call, a path) | 13 of 15 | 2 of 15 |

| Our PR | Code lines (non-test / test) | Copied | Matched maintainer PR (author) | Code lines | Copied |
|---|---|---|---|---|---|
| core-agent-linux#703 | 1042 / 459 | 5.0% | core-agent-linux#634 (piotrbartman) | 128 / 0 | 0.0% |
| core-admin#1006 | 139 / 745 | 21.4% | core-admin#827 (ben-grande) | 382 / 403 | 42.7% |
| core-admin#1011 | 288 / 498 | 9.4% | core-admin#819 (ben-grande) | 422 / 4 | 14.8% |
| core-agent-linux#712 | 450 / 0 | 1.8% | core-agent-linux#576 (piotrbartman) | 46 / 0 | 21.7% |
| core-admin#999 | 87 / 331 | 16.3% | core-admin#919 (ben-grande) | 17 / 202 | 55.3% |
| core-qubesdb#89 | 131 / 268 | 10.5% | core-qubesdb#44 (DemiMarie) | 122 / 0 | 0.0% |
| linux-utils#156 | 361 / 0 | 0.0% | linux-utils#90 (marmarek) | 344 / 0 | 18.3% |
| gui-agent-linux#280 | 2 / 314 | 0.0% | gui-agent-linux#267 (fepitre) | 272 / 0 | 2.9% |
| gui-daemon#197 | 24 / 253 | 3.6% | gui-daemon#21 (HW42) | 280 / 0 | 10.0% |
| app-linux-split-gpg2#43 | 72 / 230 | 4.0% | app-linux-split-gpg2#34 (marmarek) | 0 / 267 | 39.7% |
| rust-vmm#1 | 215 / 0 | 0.0% | core-qrexec#138 (DemiMarie) | 113 / 111 | 25.4% |
| core-agent-linux#704 | 135 / 80 | 7.0% | gui-daemon#180 (fepitre) | 222 / 0 | 20.3% |
| core-qrexec#262 | 55 / 79 | 19.4% | core-qrexec#130 (marmarek) | 26 / 136 | 70.4% |
| manager#484 | 68 / 121 | 8.5% | manager#477 (fepitre) | 49 / 103 | 0.0% |
| core-admin-linux#254 | 49 / 88 | 0.0% | core-admin-linux#111 (piotrbartman) | 184 / 0 | 4.3% |

What this shows, pattern by pattern:

- Copy-pasted code, tests included, does not run through our PRs more than through the maintainers' own. By every window size we have less. #999's 16.3% is below the maintainer median. A clone detector would not have caught #999 and would flag most maintainer PRs.
- Duplicated logic of the kind Marek named is not measurable with such a tool (section 1.1). In the 54 comments people left on 30 of our PRs, duplication is named once, on #999. What they name more often: another design preferred (8 comments, 7 PRs), more than the problem needs (3 comments, 2 PRs), AI-written text that is hard to read (3 PRs), and untested behaviour (2 PRs). See `data/maintainer_comment_categories.json`.
- Test volume runs through them as a total, not as a ratio. We add tests in 12 of 15 PRs, maintainers in 7 of 15, and ours sum to 3,466 test code lines against their 1,226. Where both write tests the ratios overlap: five of our 12 exceed 3 test lines per line of code (#1006 5.4, #999 3.8, gui-daemon#197 10.5, split-gpg2#43 3.2, and gui-agent-linux#280, an 11-line driver change with 477 added lines of test harness), and so do two of their six. So #999's ratio is high but not ours alone. What is ours is the amount a maintainer has to read, and tests that exist to reach guards (section 1.2).
- Size runs through them. Merged maintainer PRs in these repositories have a median of 4 to 24 added lines per repository. Our 122 open PRs have a median of 58 and a mean of 141, and the maintainer PRs matched here are among those authors' largest changes (features, test suites, build ports), while ten of our 15 are bug or security fixes.
- Fast revisions run through them. Of 20 cases where a person reviewed or commented and we later force-pushed, 8 pushes came within 15 minutes, 10 within 30, 14 within 2 hours; one waited more than a day, after the 12 Dec rule (`data/review_to_push_delays.json`).
- Descriptions: all 15 of ours exceed 250 visible words (median 441). The maintainers' 15 have a median of 21 and a maximum of 59.

The end-of-task check proposed in INSTRUCTIONS.md was run on all 30 (`data/shape_check_30prs.json`): all 15 of ours fail it (words 15, test ratio 5, review gap 2), and 8 of the maintainers' 15 would (review gap 7, test ratio 2, words 0). Its copy checks only warn, because they do not separate the two groups: copied non-test blocks appear in 6 of ours and 8 of theirs. The 24-hour and test-ratio limits are stricter than the maintainers' own habits: they revise within a day of a colleague's review as a matter of course. The 24 hours are what palainp asked of us on 12 Dec.

## 5. Limits

- The detector is line-based with literals normalised. It sees copied blocks, not the same logic written differently, which is the main complaint about v5.
- The comparison PRs are matched on size, so they are the maintainers' largest changes. A typical maintainer fix is far smaller and was not sampled.
- Step 10's model was not looked up. The first audit sessions of 29 Nov-1 Dec, where the finding itself came from, are omo files in the backup and were not read.
- Marek's 14 Dec remark does not say whether he meant the head he reviewed or the current one; both are described.
- Model tendencies are observations from these transcripts, not a comparison of models.
