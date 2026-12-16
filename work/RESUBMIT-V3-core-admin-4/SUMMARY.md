# RESUBMIT-V3-core-admin-4: five open PRs in QubesOS/qubes-core-admin brought to the 15 Dec standards

Lane on aws2, one session on 16 Dec 2026 from 06:11Z, on Claude Opus 5.5 (lane.conf; the writer gate found Fable unavailable, family.note). All five PRs are queued for the judge as `pr-revision`. Nothing was pushed, posted or mailed. Each PR keeps the tree of its held rework: code written by Claude models in lanes RESUBMIT-CODE-core-admin-w2b, -w2c and -w2d, checked in their transcripts (NOTES.md). This lane changed only the commit layout, the tests commits' messages, the titles and the bodies.

| PR | keep or rewrite | commits | `git diff --shortstat` against the base, PR head then this revision | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1016](https://github.com/QubesOS/qubes-core-admin/pull/1016) `[bug:mid]` | rewrite: the held rework (time limit only) replaces the Gemini-written lock version, split into fix and tests | 1c64fea5 fix, 6fdc4cb8 tests | +184 -5, then +118 -1 (tree 8e99ab47) | CI commands on main and each commit: main's 50 failing storage tests only, lint clean; arms 2 failed, 2 passed, 2 failed; merge with main 2 passed | new `proof-for-publish/QubesOS__qubes-core-admin__1016-r2` (live run of 14-15 Dec, README rewritten from the raw logs) | `RESUBMIT-V3-core-admin-4-PR-1016` |
| [#1019](https://github.com/QubesOS/qubes-core-admin/pull/1019) `[bug:mid]` | keep the code (held rework's tree), split into fix and tests; title to the fix subject | 7539c660 fix, b89a29e0 tests | +21 -2, then +21 -2 (tree 47280d1d) | as above; arms 2 failed, 2 passed, 2 failed; merge 2 passed | new `proof-for-publish/QubesOS__qubes-core-admin__1019-commits`, linking the live proof (tracker 41ee18b1) | `RESUBMIT-V3-core-admin-4-PR-1019` |
| [#1022](https://github.com/QubesOS/qubes-core-admin/pull/1022) `[bug:mid]` | keep the code (same tree as the PR head), split into fix and test; title to the fix subject | 15f36f09 fix, 4169ccc3 tests | +13 -1, then +13 -1 (tree 6b71803c) | as above; arms 1 failed, 1 passed, 1 failed; merge 1 passed | new `proof-for-publish/QubesOS__qubes-core-admin__1022-commits`, linking the live proof (tracker 9b9992e0) | `RESUBMIT-V3-core-admin-4-PR-1022` |
| [#1024](https://github.com/QubesOS/qubes-core-admin/pull/1024) `[bug:mid]` | rewrite: the held rework (two fixes in the existing test class) replaces the one-commit PR, five commits; new title | 39af086f tests (pass on main), 9650a7c1 fix 1, 9133321b tests, bcc53278 fix 2, 5aa6725d test | +201 -4, then +96 -7 (tree 250e367e) | as above; arms 3 failed, fix 1 only 1 failed, final 9 passed, both reverted 3 failed; merge 9 passed | new `proof-for-publish/QubesOS__qubes-core-admin__1024-commits`, linking the live proof (tracker b0a401bc) | `RESUBMIT-V3-core-admin-4-PR-1024` |
| [#1025](https://github.com/QubesOS/qubes-core-admin/pull/1025) `[bug:mid]` | rewrite: the held rework (guards only, second commit dropped), split into fix and tests; new title | cab7d9b6 fix, fefba24d tests | +62 -3, then +34 -2 (tree 5faa4510) | as above; arms 2 failed, 2 passed, 2 failed; merge 2 passed | new `proof-for-publish/QubesOS__qubes-core-admin__1025-commits`, linking the live proof (tracker 36a89112) | `RESUBMIT-V3-core-admin-4-PR-1025` |

No diff grew. No person asked for a change on any of the five (ben-grande's only comment on #1019 is the CI command `PipelineRetryFailed`), so no item has `reply_file`. No new live run: every tree is the one the earlier live runs installed (checked by file sha256 for #1016 and #1019, by changed-line sha256 against the installed patches for #1024, by the same one-line change for #1022, by the backport's code lines for #1025), and the brief says a commit split needs none. The plan critic asked for new live runs; RESPONSES.md of each plan round answers why not and what ran instead (the tests on the branch merged into current main).

## Council record

| PR | plan | shape (final tree) | prose (body and title) |
|---|---|---|---|
| #1016 | round 1: blocking (3), answered | round 2: clean, ship | `-body` round 1: clean |
| #1019 | round 1: blocking (2), answered | round 2: clean, ship | `-body` round 1: clean, one fact restored |
| #1022 | round 1: blocking (2), answered | round 2: clean, ship | `-body` round 1: clean |
| #1024 | round 1: blocking (2), answered (five-commit layout taken) | round 2: clean, ship; round 3 on the final series after a subject fix: clean, ship | `-body` round 1: clean, title shortened |
| #1025 | round 1: blocking (3), answered | round 2: clean, ship | `-body` round 1: clean |

Records in `COUNCIL/RESUBMIT-V3-core-admin-4-PR-<n>/` and `COUNCIL/RESUBMIT-V3-core-admin-4-PR-<n>-body/` on the lab host, each round with RESPONSES.md; the shape rounds have TREE.txt.

## Follow-ups for the orchestrator

- #1025: our comments on QubesOS/qubes-issues#8618, #9963 and #9256 still describe the dropped second commit (disposables no longer copying `created-by-*` tags) and need an edit in place, after a check that nobody quoted them. This lane couldn't read their text (anonymous GitHub API rate-limited at 06:40Z; the issue page doesn't render comments without it), so it queued no `comment-edit`. The earlier lane RESUBMIT-CODE-core-admin-w2d recorded the same need.
- #1016: the old title promised a lock; QubesOS/qubes-issues#11373 (ours) may still describe the lock version. Not checked here.
- The held items RESUBMIT-CODE-core-admin-w2b-1016, -w2c-1019, -w2c-1022, -w2c-1024 and -w2d-1025 are superseded by these items and must not be applied.

## Proof folders to publish

Each README was written by Claude Opus 5.5 in this lane and checked with `style-check --kind issue` (no failure); no file matches the tracker's `.gitignore` (`git check-ignore --no-index --stdin`: nothing ignored). Host names in `ci/*/env.txt` are replaced by "(lane host)".

| Folder in `proof-for-publish/` | For | Links |
|---|---|---|
| `QubesOS__qubes-core-admin__1016-r2` | #1016: the live run of 14-15 Dec (raw logs, scripts), CI per commit, unit arms | replaces tracker ba8b437d (the lock version) |
| `QubesOS__qubes-core-admin__1019-commits` | #1019: CI per commit, unit arms | live proof at tracker 41ee18b1 |
| `QubesOS__qubes-core-admin__1022-commits` | #1022: CI per commit, unit arms | live proof at tracker 9b9992e0 |
| `QubesOS__qubes-core-admin__1024-commits` | #1024: CI per commit, arms per fix, patch-to-commit check | live proof at tracker b0a401bc |
| `QubesOS__qubes-core-admin__1025-commits` | #1025: CI per commit, unit arms | live proof at tracker 36a89112 |

## Models used, per step

From this session's transcript (every assistant message on `claude-opus-5-5`), the writer sessions' MODEL.txt (`claude-opus-5-5` for all five bodies), the council summaries, RESUBMIT-ATTRIB/attribution.json and the earlier lanes' transcripts on aws2. The full record is in each item's `models` field.

| Step | #1016 | #1019 | #1022 | #1024 | #1025 |
|---|---|---|---|---|---|
| finding | unknown (attribution.json) | unknown | Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon (lane EXP-U5) | a person (rustybird); the full-queue hang Claude Opus 5.5, reproduced by Claude Fable 5.2 | persons (#8618, #9963, #9256) |
| verification, earlier | Claude Fable 5.2, Claude Opus 5.5 (live, 14-15 Dec) | unknown (live of 12 Dec); Claude Fable 5.2 (unit) | Claude Opus 5.5 (live); Claude Fable 5.2 (unit) | Claude Opus 5.5 (12 Dec); Claude Fable 5.2 (live of 14 Dec) | Claude Opus 5.5; Claude Fable 5.2 (live of 14 Dec) |
| verification, this lane | Claude Opus 5.5: CI per commit, arms, merge with main | same | same | same, plus arms per fix and the patch check | same |
| code | Claude Fable 5.2 and Claude Opus 5.5 (lane w2b); split and tests message Claude Opus 5.5 | Claude Opus 5.5 (lines), Claude Fable 5.2 (test, message); split Claude Opus 5.5 | Claude Opus 5.5 (line, test), Claude Fable 5.2 (message); split Claude Opus 5.5 | Claude Fable 5.2 (fixes, tests); layout and tests messages Claude Opus 5.5 | Claude Fable 5.2 (revision); split Claude Opus 5.5 |
| review, earlier | Claude Fable 5.2, Gemini 4 Carbon; council RCW2B-1016 (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5) | council w2c-PR1019 (Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon, GPT 6.3 Astra) | judge JQ17-U5 (Claude Opus 5.5); council w2c-PR1022 | council w2c-PR1024 | council RESUBMIT-w2d-1025 |
| review, this lane | GPT 6.3 Astra (plan, shape, prose) | same | same | same, plus shape round 3 | same; the title's prose turns fell back to Gemini 4 Neon |
| text | Claude Opus 5.5 (prose_writer.py), cuts by GPT 6.3 Astra, disclosure by Claude Opus 5.5 | same, one fact restored by Claude Opus 5.5 | same | same, title cut by GPT 6.3 Astra | same |
| kind judgement | bug:mid kept, Claude Opus 5.5; GPT 6.3 Astra agreed | same | same | same | same |
| proof README, decision, facts, push file, item | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |

## Checks and cleanup

- style-check on every commit message, branch, body and proof README: no failure; every WARN has its sentence in NOTES.md.
- No VM, qube or lab was started; aws3 and aws4 didn't answer on ssh, so the test containers ran one at a time on aws2 with `--rm`; no package was swapped anywhere.
- `skills loaded` and `guide read` lines are at the top of NOTES.md. The JS kernel restarted twice (a stopped cell and an idle park); these were not context compactions, and no edit followed without the skills in context.
