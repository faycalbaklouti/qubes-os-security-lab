# RESPONSES: RESUBMIT-V3-unman-shaker-2-PR-38, round 1 (plan), critic GPT 6.3 Astra

Author: Claude Opus 5.5. Diff `git diff --shortstat 963a992`: `1 file changed, 1 insertion(+), 1 deletion(-)` before
and after this round (the code is unchanged).

## BLOCKING

1. Baseline counted twice, no separate revert arm. **Rejected, with the claim made exact.** The orchestrator's brief
   for this lane says: "A commit split alone needs no new end-to-end run: the tree is unchanged". The code stays
   (option A, which the critic also chose), so the shipped tree and the proof's patched file are the same bytes
   (`git-qrexec` SHA-256 `21437f18...` installed in the proof). The reverted tree's `git-qrexec` is byte-identical
   to main's (`d5dea509...`), and the failure on main was observed in three separate runs on the page:
   `logs/test-stock.log`, `logs/loop-stock.log` and `logs/supporting/test-stock-run1.log`, plus the container runs.
   What I change: DECISION.md no longer calls the main run a "third arm"; it says the proof has before and after
   runs and no revert run, and FACTS.md and the body claim no revert run.
2. Trace folds omit the regression evidence. **Accepted.** FACTS.md now has a third fold, "Regression: Debian 13
   client (dash), main and this PR", with the decisive lines from `logs/test-stock.log` and `logs/test-fixed.log`,
   and the after fold keeps the `~/log` line of `logs/loop-fixed.log` (30 lines, all the request line). Each fold
   starts with the command the test script ran (`git clone -q "ext::git-qrexec <server> 3 big"`, the same for
   `small`, `git push -q sg master:refs/heads/<label>-<n>`, the README pull flow), quoted from
   `scripts/client-test.sh`.
3. Duplicate check contradicts the merge evidence. **Accepted.** `refs/pull/21/head` exists for every PR, so it says
   nothing about state. Anonymous search on 16 Dec: `repo:unman/shaker is:pr` gives #1 (open, typo fix), #21
   (closed, merged 2022-12-21, tlaurion), #36, #37, #38 (open, ours); `repo:unman/shaker git-qrexec` gives only #36
   and #38; `repo:unman/shaker sys-git` gives #36, #38 and #21. So no issue or other PR reports this bug, and #38
   has no linked issue. DECISION.md is corrected to say this.

## NON-BLOCKING

1. "Preferred by the maintainer: A" overstates. **Accepted.** PLAN.md now says "I prefer A", with #21 as evidence
   only that unman accepts a contributor's own subject form.
2. Lead wording. **Accepted in substance.** FACTS.md gives the lead as "`git clone`, `git pull` and `git push`
   through sys-git can hang or fail on client qubes whose `/bin/sh` is bash, which includes every Fedora template."
   "can" matches the evidence (1 of 5 and 2 of 30 worked on main).
3. Shell rule reads as general. **Accepted.** The bash manual says an asynchronous command without job control gets
   `/dev/null`, yet the observed bash runs lose data for this pipeline. FACTS.md now says what was observed: under
   bash the logging pipeline's `cat` reads input meant for sys-git; under dash it reads `/dev/null`. The general
   POSIX sentence is dropped from the visible facts; the Qubes-free reproducer stays on the proof page.
4. "git's stdin" and "the log still gets the request line". **Accepted** for the body: FACTS.md says "redirect the
   logging pipeline's input from `/dev/null`, so it still records the request line without reading git's data". The
   signed commit is not rewritten.
5. "his own setup sees no change". **Accepted.** Replaced in PLAN.md by "Debian clients using dash keep the existing
   behaviour", with the observed Debian results in the testing fold.
6. Formatting and disclosure check. **Accepted.** FACTS.md places release, states, client versions, results,
   limits and the proof link in the bold fold; role names in excerpts; container matrix and version table on the
   proof page only; #36 left out of the body (it explains no test limit). The disclosure sentence is added by me
   after the writer, and the pipeline writes the per-step models table into the proof page from the item's
   `models` field.

## Choice

Option A (keep commit abb38d4, tree 2e22e0cf; no split), lead (1). The critic chose the same.
