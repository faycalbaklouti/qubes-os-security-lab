# Push instructions for the judge: QubesOS/qubes-video-companion#49

`[bug:low]`, no security claim (denial of service only). New title: `Ignore malformed webcam parent and format entries [bug:low]` (`PR-49/title.txt`), the fix commit's subject plus the tag.

## What is pushed

Two commits that replace the PR's only commit, `8cc65e2e89a6a01e84e127f322589a84a7e7016d`. The code was written again in this lane by Claude Opus 5.5, because DEEP-ATTRIB records that Gemini 4 Carbon wrote the original. The fix and its test are separate commits (tests after the fix, because the test needs it).

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-video-companion-2/PR-49/qubes-video-companion-49.bundle`, ref `refs/heads/fix/core3ext-qdb-hardening`, sha256 `7c685142ac2727080b750b30db8bc3177a75bdc3324c6d4cd0812ebf1d96e32b`, prerequisite `b9a06e94a758964304aa1cdee7e821c888cecc3b` |
| Commit 1 (unsigned) | `49535aa092ed5d207deccb68129ebf2dd141fc8a` `Ignore malformed webcam parent and format entries`, tree `24a13c99169e2d446ea0ebc09a7c503f8be9ea92` |
| Commit 2 (unsigned), head | `a281b9ff61e58410db26bcfc25549dea491d2114` `tests: list webcams with malformed QubesDB entries` |
| Tree, as reviewed in the shape round | `7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be` (COUNCIL round 3, `TREE.txt`, `VERDICT: ship`) |
| Base | `main` `b9a06e94a758964304aa1cdee7e821c888cecc3b` |
| Author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| Diff against `main` | `2 files changed, 28 insertions(+), 20 deletions(-)` (fix `+8 -20`, test `+20`); the PR head: `1 file changed, 15 insertions(+), 5 deletions(-)` |
| Commit messages | `PR-49/commit-msg-fix.as-committed.txt`, `PR-49/commit-msg-test.as-committed.txt` |

## Steps

1. Re-read the PR and QubesOS/qubes-issues#11381. Expected: open, head still `8cc65e2e`, no review, no comment, `main` still `b9a06e94`. If a person has written since, stop: their request goes back to an implementation lane.
2. In a clone of the fork: `git fetch <bundle> fix/core3ext-qdb-hardening`, check out `FETCH_HEAD`, check `git rev-parse 'HEAD^{tree}'` = `7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be` and the identity with `git log --format='%an <%ae> | %cn <%ce>' b9a06e94..HEAD`.
3. Sign both commits without changing the trees: `git rebase --exec 'git commit --amend --no-edit -S' b9a06e94`. Check the head tree again (and `HEAD~1^{tree}` = `24a13c99...`).
4. `git push --force-with-lease=fix/core3ext-qdb-hardening:8cc65e2e89a6a01e84e127f322589a84a7e7016d <fork> HEAD:fix/core3ext-qdb-hardening`. It's a force push because the new commits replace the PR's only commit, which has no review.
5. Set the title from `title.txt` and the body from `body.md`. https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98159d9f8d9919c1d95df3590f33585adb74edbb/proofs/QubesOS__qubes-video-companion__49/README.md in the body is the proof folder `proof-for-publish/QubesOS__qubes-video-companion__49/`, published as the new revision of `proofs/QubesOS__qubes-video-companion__49/` (it replaces the 12 Dec README, which describes the old head); point it at the commit with the 'Models used for each step' table, as the pipeline does.
6. No comment: nobody asked anything.
7. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.
