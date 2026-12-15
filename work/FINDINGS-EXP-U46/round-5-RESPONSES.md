# Responses to council round 5 (prose), item FINDINGS-EXP-U46

Author of the revisions and of these answers: Claude Opus 5.5.

Round 5 judged the round-4 fixes and the seven pages as a whole. GPT 6.3 Astra blocked on one sentence that had
been on the list-deps README since round 1. The sentence was wrong, and it is fixed; no point is rejected. The
next round is the one arbiter round that the council skill allows after round four. It asks whether each fix
resolves its point the way the maintainers would want.

## GPT 6.3 Astra

Blocking:

1. "The function `is_safe_dep()` is there to keep shell characters and paths out of that list" (list-deps README,
   W1, T7): the builder accepts file paths on purpose.
   Fixed. At `12fc331b` `is_safe_dep()` refuses a name with a `..` component or with a character outside its
   pattern (`qubesbuilder/cli/cli_list_deps.py` lines 46 and 52-71). `tests/test_cli_list_deps.py` requires
   `/etc/fedora-release` to pass (line 80, test at line 84), and `_normalize_for_cache()` to keep
   `/etc/fedora-release` and `/usr/bin/perl` (lines 140-142). Now: "The function `is_safe_dep()` keeps shell
   characters and `..` path components out of that list. It accepts file paths, which RPM spec files can list as
   build dependencies." The tried patch keeps file paths too: its new pattern allows `/` as the first character,
   and the 51 tests, `/etc/fedora-release` among them, passed with it. So no other sentence about the patch
   changes. In the same paragraph "So these pass" became "So the first five of these pass", because the last two
   lines of the excerpt show names that the check refuses.

Non-blocking:

- The first sentence of the audit page claims no way at all, while the page names the known copy-out gap (T1,
  T7). Fixed: "This audit found no new way in which one job of qubes-builderv2 can change what a later, different
  job trusts." The known gap stays explained under "Builder: caches".
- "Their one credential is the per-job token of GitLab" is broader than the search (W1, T7). Fixed: "The only
  token they use is the per-job token of GitLab, ...". The signing key that the templates generate is no project
  secret, and the configuration of the runners stays under "Not assessed".
- "CI builds take their chroot caches from ... `main`" also covers the older templates (T7). Fixed: "The templates
  for R4.2, R4.3 and devel take their chroot caches from jobs on the `main` branch of qubes-builderv2, not from
  pull request jobs." `devel/`, `r4.2/` and `r4.3/gitlab-base.yml` (lines 73, 72 and 73) call `gitlab-chrootv2`,
  which downloads the `cache-<dist>` artifacts of `main` (line 13); `r4.1/gitlab-base.yml` (lines 91, 115, 137)
  calls the older `scripts/gitlab-chroot`.
- "so the builder would not notice a failed copy" claims more than the missing check shows, and the next sentence
  repeated the qualification (S3, S4, T7). Fixed: "The executor also ignores the exit status of `scp`, so it can
  miss a failed copy. No failed copy was tried, and nothing was sent for it."
- The trigger sentence of the advisory leaves out that a request with a label goes another way (T7). Fixed in the
  precondition sentence, where the condition belongs: "The precondition is an `openQArun` comment on the pull
  request without a `PR_LABEL` value. A comment with one starts a GitLab pipeline on `main` instead."
  `run_test_pr()` returns `schedule_pr_build()` for a comment with `PR_LABEL` (`api/gitlab_api.py` lines 511-514)
  before it looks at any archive, and that function triggers a pipeline with `ref` `main` (lines 440 and 466).
  The published proof says the same ("A command that sets `PR_LABEL=` schedules a combined build").
- Placement and priority, the audit structure, the five proof pages, D0 and the links: kept, as Astra advises.

Choice (option (c) of PLAN.md item 3): agreed, unchanged.

## Gemini 4 Neon

Non-blocking:

- The `lead` warning on the list-deps README and the S6 warnings on the `Models used:` lines: kept, and each has
  its sentence in SUMMARY.md. The one-line model trailer is the prescribed form (D2.1), and `qb list-deps` is the
  command a user types (W1); moving it out of the first sentence would hide what the page is about.
- "Two names in the log of the run were replaced" (copy-out README, S2): fixed, "Two names were replaced in the log
  of the run." The passive keeps its topic as the subject (S3).
- Number 75: free at `dc221b98`, and SUMMARY.md lists the places to change if another lane takes it first.

Choice: agreed, unchanged.

## Gemini 4 Carbon

No review: the critic timed out after 900 s, and its file holds only a preamble (306 bytes). It is not counted,
and the pages credit no review to it for this round.

## Size

From the round-5 input to the round-6 input the pages changed by 14 insertions and 12 deletions in four files
(`git diff --no-index --shortstat`), from 882 to 884 lines. The two extra lines are the sentence that file paths
are accepted and the label case in the precondition of the advisory, which the facts need. The whole delta is
`round6-delta.diff`, given to round 6 as context.
