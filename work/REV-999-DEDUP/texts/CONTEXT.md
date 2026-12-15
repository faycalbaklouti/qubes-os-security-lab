# Context for the texts of the revision of QubesOS/qubes-core-admin#999

Facts only; the plan is in `PLAN.md`. Files named here are in the same folder unless a path is given.

## What the maintainer said

- Marek Marczykowski-Górecki, status room, 14 Dec 2026, morning: "Honestly the quality of descriptions specifically
  (but sometimes code too) is not very high... AI-assisted is one thing, but unfiltered LLM output is another".
- The same day, 11:42 UTC, asked for an example of low code quality in our PRs: "For example the amount of
  duplication in https://github.com/QubesOS/qubes-core-admin/pull/999".
- His review on the PR, 11 Dec 19:11 UTC, on the old `_expire_rules()`: "This now iterates 3 times over the rules,
  and duplicates some of the code in `self.save()`. And the fragment below duplicates it even more. I think this
  could be improved by `_expire_rules()` doing just that - removing expired rules from `self.rules` and return some
  useful information (for example if any rule was expired, or maybe time of the next expiring rule) - to be used by
  the caller to call save, firing an event or similar when needed."
  (https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763)
- 11 Dec 19:37 UTC, on the old `domain-load` handler: "This looks like excessive micro-optimization. It's okay to
  simply always load firewall on domain load"
  (https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983)

## What is on the PR now

- Title: `firewall: resync and schedule expiring rules on load/clone [sec:mid]`.
- Body: `current-body.md`, 448 visible words, 4 headings outside folds, 2 folds. It describes
  `_on_expire_timer()`, a returned tuple and cancel hooks that the new commit does not have.
- Our two replies to his review were posted 19 and 6 minutes after his comments. The first had 91 words and also
  announced a fix to `test_006_auto_expire_rules`; the second had 17.
- No comment or review by anyone since 11 Dec 19:43 UTC (page read on 14 Dec 15:38 UTC).

## What will be pushed

- One commit, `firewall: schedule rule expiry on load and clone`, 4 files, +111 -14 (the PR head is +589 -26). The
  patch with its message is `0001-firewall-schedule-rule-expiry-on-load-and-clone.patch`. Its body has 9 text lines
  and already says: the cause, the change, why the timer no longer reloads the file, and why the existing
  `test_006_auto_expire_rules` changed.
- Shape review: three rounds, the last two clean (three critics, `ship`).
- Proof: `README.md` (the proof folder's page that the body links), with the live before and after runs on
  Qubes OS 4.3.2 and the unit-test results.

## Numbers from the repository's guide and the skills

- Merged human PRs in qubes-core-admin: visible words median 37, p75 59, p90 116. Maintainers median 24, other
  contributors 61. Merged PRs from AI-assisted accounts or ours: median 104. Reference for our PRs: 90 typical, 180
  long ("a reference, not a gate"). No human PR has folds, headings are in 2%.
- "See commit message" is a usual form for a one-commit PR there
  (https://github.com/QubesOS/qubes-core-admin/pull/972). Marek merges every commit as written; the PR title and body
  never reach history.
- ben-grande: AI "tends to generate very verbose descriptions, even on changes that are very simple"
  (https://github.com/QubesOS/qubes-core-admin/pull/905).
- Replies that maintainers approved: median 13 words. A revision reply is one or two sentences, what changed and
  where, with nothing the diff already shows.

## Lines our own rules require in every PR body

Security grounds for a `sec` item (attacker and what they control, boundary, precondition and how common, what was
shown); the verification result with one proof link; the full traces folded, one fold per run; the issue line; whether
4.3 is affected; `Models used: ...`; `Written with AI assistance.` last. In the draft the grounds and the trailer
lines alone have 129 visible words (grounds 67, model line 44, issue and release lines 14, disclosure 4).

## The drafts

- `pr-body.md`: option A of the plan, 291 visible words, four folds. `style_check.py --kind pr-body`: 0 failures,
  1 warning (the model line counted as a long sentence).
- `reply.md`: option R1 of the plan, 39 words and the disclosure line (65 in all). `style_check.py --kind reply`:
  0 failures, 0 warnings.
