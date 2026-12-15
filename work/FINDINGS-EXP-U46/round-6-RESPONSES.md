# Responses to council round 6 (prose, arbiter round), item FINDINGS-EXP-U46

Author of the revisions and of these answers: Claude Opus 5.5.

Round 6 is the arbiter round after round five. Its first run, at 13:39 UTC, ended `incomplete`: every new `omo`
process on the lane host failed with `EMFILE` because root had reached the cap of 128 inotify instances. After
the cap was raised at 13:43 UTC (`sysctl -w fs.inotify.max_user_instances=1024`), the round ran again with the
same question and context. The incomplete run is kept as `council-round-6-incomplete-1339.log` and
`council-round-6-incomplete-1339-SUMMARY.md` in the lane dir.

The second run has two valid critiques. GPT 6.3 Astra blocked on one point, which a round-5 fix had brought in.
Gemini 4 Neon was ready and raised the same two matters as non-blocking points. Gemini 4 Carbon timed out. The
arbiter round's decision is followed: every point is accepted, and the text says what the code does. Round 7
judges the final text, so that the text delivered is exactly what a council round saw.

## GPT 6.3 Astra

Blocking:

1. "A comment with one starts a GitLab pipeline on `main` instead" (advisory, and the matching bullet on the audit
   page; T7, W4) overstates what the label branch does.
   Fixed. At `75ca7bdb` `run_test_pr()` answers HTTP 400 for a malformed or empty label (`api/gitlab_api.py`
   lines 511-513) and otherwise calls `schedule_pr_build()` (line 514). That function answers HTTP 404 when the
   GitLab trigger is not configured (lines 440-442), and the token is `None` by default (line 43); only with a
   trigger does it ask for a pipeline with `ref` `main` (line 466). No branch with `PR_LABEL` unpacks an archive.
   The advisory now reads: "The precondition is an `openQArun` comment on the pull request without the
   `PR_LABEL` parameter. With that parameter the API unpacks no archive. It refuses a malformed label, and it asks
   GitLab for a pipeline on `main` only if a GitLab trigger is configured." The audit page now reads: "With a
   label it checks only the label. If a GitLab trigger is configured, it then passes up to 14 allow-listed
   variables on to a GitLab pipeline on `main`, and otherwise it answers HTTP 404."

Non-blocking:

- "keeps shell characters and `..` path components out" also covers the comparison operators, which the function
  accepts (list-deps README, W1, T7). Fixed: "The function `is_safe_dep()` accepts a name alone, or a name, a
  comparison operator and a version. It refuses a name with a `..` path component or with a character outside
  its pattern, but it accepts file paths, which RPM spec files can list as build dependencies. The pattern allows
  a hyphen, a colon and a slash in any position." The forms and the operators are in
  `qubesbuilder/cli/cli_list_deps.py` lines 46-71 (`_OPS` at line 48).
- "no new way", the Windows sentence, the two CI sentences, the copy-out sentence, placement and priority, the
  structure of the audit page and the proof pages, links and disclosure: kept, as Astra advises.

Choice: agreed, unchanged.

## Gemini 4 Neon

Non-blocking:

- The same sentence of the list-deps README: `<` and `>` are shell characters and pass as operators. Fixed with
  Astra's point above; the sentence now names the accepted forms instead of claiming that shell characters are
  kept out. Neon also notes that the Arch chroot plugin joins the package list into one shell command without
  quoting (`qubesbuilder/plugins/chroot_archlinux/__init__.py` lines 61-86). That is a new observation from
  source reading, not part of this audit's findings and not run, so it stays off the public pages; SUMMARY.md
  hands it to the orchestrator as an unverified lead.
- The advisory precondition: an empty or malformed `PR_LABEL` gets HTTP 400. Fixed with Astra's blocking point.

Choice: agreed, unchanged.

## Gemini 4 Carbon

No review: the critic timed out after 900 s, and its file is empty. It is not counted, and the pages credit no
review to it for this round.

## Size

From the round-6 input to the round-7 input the pages changed by 10 insertions and 8 deletions in three files
(`git diff --no-index --shortstat`), from 884 to 886 lines. The two extra lines are the label branch in the
advisory, which now gives both answers of the API, and the HTTP 404 case on the audit page. The whole delta is
`round7-delta.diff`, given to round 7 as context.
