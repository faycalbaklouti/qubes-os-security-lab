# Responses to council round 4 (prose), item FINDINGS-EXP-U46

Author of the revisions and of these answers: Claude Opus 5.5. Attempt 5 of the lane ran this round; its model
route stopped answering before it could answer the critics, so attempt 6 wrote this file.

Round 4 came back `RESULT: clean` with two valid critiques, both from Google models (Gemini 4 Neon and Gemini 4
Carbon). Neither blocked. GPT 6.3 Astra returned only a preamble and the Anthropic slot (configured Claude Fable
5.2) ended without an answer, so neither counts as a review. Two of Neon's non-blocking points are wrong facts on
the pages, so every point was fixed and round 5 judges the changed pages.

## Gemini 4 Neon

Non-blocking:

1. The credential sentence on the audit page is too broad (T7): `scripts/gitlab-deploy` at `47b178b8` reads
   `GITHUB_API_TOKEN`.
   Fixed. `scripts/gitlab-deploy` is a Travis script (`TRAVIS_BRANCH`, `TRAVIS_COMMIT`) that sends
   `GITHUB_API_TOKEN` to the GitHub API (lines 5-25). `git grep gitlab-deploy 47b178b8` finds no caller, and its
   last change is `6d4bdbc` (2021-02-08). A grep for variables named like a token, key, secret, password or
   credential finds only that script and the two `JOB-TOKEN: $CI_JOB_TOKEN` lines of `scripts/start-openqa-iso`
   (line 22) and `scripts/start-openqa-repo` (line 45); both endpoints are routes of `api/gitlab_api.py` (lines 299
   and 626). The bullet now reads: "The GitLab templates and the scripts they call name no project secret. Their
   one credential is the per-job token of GitLab, which a job sends to the openQA trigger API. The API accepts the
   token only for jobs on its branch allow-list. One script left from Travis CI, `scripts/gitlab-deploy`, reads a
   GitHub token, but no template calls it." New row in EVIDENCE.md.

2. "The source and build stages copy from it" names a plugin prefix as a stage, and only the RPM prep plugin
   reads the cache (W1, T7).
   Fixed. `qubesbuilder/common.py` lines 32-41 name the stage `prep`. `plugins/source_rpm/__init__.py` (stage
   `prep`, line 52) copies the chroot cache into its cage (lines 247-258); `source_deb`, `source_archlinux` and
   `source_windows` don't read it. The build plugins for RPM (lines 286-294), Debian (289-302) and Arch (303-322)
   do, and Windows has no chroot. Now: "The build stages for RPM, Debian and Arch copy from it, and so does the
   prep stage for RPM." In the next bullet "Build stages copy the cache into their cage" became "The stages that
   read the cache copy it into their cage", so that sentence covers the prep stage too. New row in EVIDENCE.md.

3. "That is a reliability bug" presents an untested code reading as a confirmed bug (S4, T7).
   Fixed. The code shows the missing check: `copy_in`, `copy_out` and `_scp_file` in `executors/windows.py`
   (lines 292-382) call `execute()`, which returns the exit status without raising (`executors/__init__.py` lines
   178-199), and drop it. No failed copy was run. Now: "No failed copy was tried, so this reliability bug is seen
   only in the code. Nothing was sent for it."

4. "It happens when someone requests a test run" in the grounds of the advisory (W2, W7).
   Fixed: "The API does this when someone requests a test run for that pull request."

5. Heavy subjects (S2) on six lines and the pleonasm "again from scratch".
   Fixed, all of them. Audit page: "Packages reach it only from the build and sign stages of the same builder."
   Audit-runs README: "A symlink to a file ends up in the published directory, ...", "The benign archive and the
   symlinked `repo` give the same results as above.", "The fix refuses a real archive: the `publish:repo` archive
   of qubes-core-qrexec from GitLab job 18935130851. It holds the two symlinks ...", and "was written from
   scratch". List-deps README: "Its pattern for a name allows a hyphen, a colon and a slash in any position."

Choice (option (c) of PLAN.md item 3): agreed, unchanged.

## Gemini 4 Carbon

Non-blocking:

1. Keep placement, structure, linking and layout, and check at apply time that number 75 is still free.
   Kept. Number 75 is free at tracker `dc221b98`: folder `02` ends at 65 and `docs/audits/` doesn't exist yet.
   SUMMARY.md lists every place to change if another lane takes 75 first.

2. Credit Gemini 4 Carbon as a reviewer on the allow-list page, and hand the PR #70 precondition note and the
   patch `03` row note to the orchestrator in SUMMARY.md.
   Fixed: the model line of that page now names "GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus
   5.5" as reviewers of its text; Carbon reviewed it in this round. Both notes are in SUMMARY.md, as planned.

Choice: agreed, unchanged.

## GPT 6.3 Astra and the Anthropic slot

Neither gave a review: Astra's file holds only a preamble (133 bytes), and the Anthropic slot ended with "no
agent_end" and an empty file. They are not counted, and the pages credit no review to them for this round.

## Size

From the round-4 input to the round-5 input the seven pages changed by 23 insertions and 21 deletions in five
files (`git diff --no-index --shortstat`), from 880 to 882 lines. The two extra lines are the corrected stage
sentence and the sentence about the Travis script, which the facts need. The whole delta is `round5-delta.diff`,
given to round 5 as context. The tracker base moved from `14dd354b` to `dc221b98`; no commit in between touched
these files or the pages they link.
