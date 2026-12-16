# QubesOS/openqa-tests-qubesos#70: decision

**Keep the code and the commit.** Queue kind `pr-keep`: the branch stays at the PR head `077adcd14c34e875e142e5c8c766977e427af154` (tree `e407fbde02ddf49a6655b1862e340c435581597d`), and only the description changes.

Written by Claude Opus 5.5 (lane RESUBMIT-V3-openqa-tests-qubesos) on 16 Dec 2026, after reading the PR, the code around it and the records of the lanes that wrote it.

## State read (16 Dec, 03:40 to 03:50 UTC)

- Open, not a draft. Base `main` at `75ca7bdbab520b1d09b50c30da3a412c19de3ac1` and head `077adcd` (both from `git ls-remote`; the fork branch `fix/repo-artifact-symlinks` has the same head). One commit, signed, one file, +47/-26.
- No review, no review comment, no comment (snapshot taken 2026-12-16T03:03:15Z; the PR was last updated when it was opened, 2026-12-14T22:02:23Z). Nobody asked for a change, so there is no reply.
- No earlier rework of this PR exists: no RESUBMIT lane or queue item names openqa-tests-qubesos. The two earlier items of this finding are held and superseded (`JUDGE-QUEUE/held/EXP-U46-openqa-repo-artifact-symlinks-pr.md`, `JUDGE-QUEUE/held/EXP-U46-ver-openqa-repo-artifact-unpack-pr.md`). The posted commit came from lane EXP-U46-FABLE-PR (`JUDGE-QUEUE/done/EXP-U46-FABLE-PR.md`).

## Who wrote the code

Lane EXP-U46-FABLE-PR, 14 Dec. In its transcript on aws2 (`/srv/lanes/EXP-U46-FABLE-PR/out.jsonl`), all four edits of `repo/api/gitlab_api.py` (15:31, 15:56, 15:57 and 16:19 UTC) and the commit amendments are assistant messages of `anthropic/claude-fable-5-2`. The session moved to Claude Opus 5.5 at 20:02 UTC, after provider errors, and then wrote only text. The last change to the commit, at 17:49 UTC, changed only the message (tree unchanged), and Fable wrote it too. So the code is Claude Fable 5.2's, and this lane reuses it unchanged.

## Owner note (C1.2)

1. Owner: the step that downloads the `publish:repo` archive of a GitLab job and publishes it as a build in `TARGET_REPO_DIR`. Both entry points need it: `run_test()` (the CI job's call) and `run_test_pr()` (an `openQArun` comment). On `main` each has its own copy of the download, the `unzip` call and the rename loop.
2. Existing code that does part of the job: `zipfile`, which this file used until marmarek's 500709b ("zipfile module doesn't support symlinks in zip archives, change to unzip subprocess"); the `untrusted_` naming of `verify_webhook_obj()` in the same file; raising on a failure, as every other step in this file does (Flask answers 500).
3. Sibling entry points: the two above. `schedule_pr_build()` unpacks nothing.
4. Places this patch changes: one new helper `unpack_repo_artifact()` and the two call sites, which now call it.

Duplication counts (C3.7), `git show <ref>:api/gitlab_api.py | grep -c -F`:

| expression | base `75ca7bdb` | head `077adcd` |
|---|---|---|
| `artifacts/download` | 2 | 1 |
| `unzip` | 2 | 0 |
| `get rid of 'repo' dir nesting` (the rename step) | 2 | 1 |
| `iter_content(chunk_size=8192)` | 2 | 1 |

## Why the code stays

- It fixes the cause where the state is owned: the archive is unpacked once, by one helper that both entry points call, and no second place does the same job.
- Size: 73 changed lines, all non-test (47 added, 26 removed), above the 30 of C3.1. 26 of the removed lines are the two copies that the helper replaces. I looked for a smaller change, and none fixes both effects. A check for a symlinked `repo` alone leaves the published symlinks. A search for symlinks after `unzip` was the first fix of this finding: it refused the real Arch archives, and it was skipped when `unzip` failed after writing a symlink (held item EXP-U46-openqa-repo-artifact-symlinks-pr). A walk over the unpacked tree also misses a symlink below a directory stored with mode 0311 (proof, `function-check/check-after-unzip.log`).
- It reuses what the file had: `zipfile` again, plus re-creating only the symlinks that `repo-add` makes, which is what 500709b needed `unzip` for.
- No behaviour changes beyond the bug except what the change of unpacker brings, and the commit message names it: modes and times now come from the service umask.
- The commit message passes `style-check --kind commit-msg` with one WARN (the `api:` prefix, answered in NOTES.md: marmarek uses it for this file).
- The council of 14 Dec judged this exact tree: shape round 4 (GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, three times `ship`, nothing to delete). This lane runs a new shape round on the same tree under the current one-critic rule.

## Commits and tests (15 Dec standard)

- One commit, and no test in it. The repository has no unit tests and no CI (guide, section 3; marmarek on PR #36: "I don't think this repo has any tests"), so there is no test commit to split off. Adding a test framework would be new machinery (C3.2).
- The commit passes on its own what the repository can check: `python3 -m py_compile api/gitlab_api.py` passes on base and head, and pyflakes prints the same single pre-existing warning on both (`job_details` assigned but never used; line 632 on `main`, 653 on the head). Output in `checks.txt`.
- The end-to-end proof ran on this tree on 14 Dec and still holds, because the tree is unchanged: three passes in openSUSE's openQA container with Apache and two nginx configurations (`main`, the fix, the fix reverted), with the three real archives as the regression check, and the function-level check of 59 archives. No new run.

| | `git diff --shortstat` against `main` `75ca7bdb` |
|---|---|
| PR head `077adcd` (before) | 1 file changed, 47 insertions(+), 26 deletions(-) |
| final branch (after, the same commit) | 1 file changed, 47 insertions(+), 26 deletions(-) |

## What changes

- The description only. The current body has 608 visible words, a table of test results in the visible text, four folds with the full logs and the older `Models used:` line. It is written again by `prose_writer.py` from FACTS.md: the security grounds first, a bold testing fold of five sentences, one plain fold per run (before, after, a real archive, reverted, function check) with the decisive lines only, the full logs on the proof page, and the one-sentence disclosure.
- The title stays `api: refuse unexpected symlinks in a repo artifact [sec:low]`, the commit subject plus the tag.
- The tag stays `[sec:low]`: the independent review (EXP-U46-PR-REVIEW, Claude Opus 5.5) judged it, the judge agreed on 14 Dec, and nothing found since changes the grounds. The tracker advisory sits in folder 02, but a folder never changes the kind.
- The proof page stays as published at tracker commit `4c136ed641f0215b16a3496d547ee3b059851530`. Its README is byte-identical on the lab host today. The pipeline adds the per-step model table before the pre-judge.
