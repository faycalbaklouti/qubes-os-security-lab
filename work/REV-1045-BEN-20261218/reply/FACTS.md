# Facts for the reply to ben-grande on QubesOS/qubes-core-admin#1045

Readers: ben-grande (author of the upstream disposable start/kill/cleanup work in #867) and marmarek (merges release4.3).
This is a top-level comment on the PR that answers ben's comment of 2026-12-18 10:28 UTC. Quoting one line of his
comment at the top is fine, as maintainers do in this repository.

## ben's comment, verbatim

> > As ben asked in the status room, this fixes the regression that #1005 brought to release4.3 in qubes-core-dom0 4.3.55, instead of reverting it.
>
> Yes, but Marek has to upload new package to R4.3 stable, the backported changes will have to be reverted, as they aren't ready.
>
> > #1005 took "Skip cleanup of named disposables" from #867 but not the commits that make `kill()` cancel a start in progress first. Like `admin.vm.Remove`, `cleanup()` now takes the qube's startup lock. It waits for startup to finish before checking whether the qube still exists.
>
> Hm... that was one of the alternatives considered, but the downside is that it has to wait for the full startup. The set of patches to make all of the cleanup, kill, start, work well, are several commits. I'd prefer them to be backported then use another solution. Marek may prefer to wait for the full startup though, it seems like an easy fix for R4.3 without him having to review even more changes.

## What the reply must say

1. Agree with the trade-off, in one sentence: with this PR, `cleanup()` waits for the whole start of the disposable
   before it removes it. Do not argue for this PR or against the backport; the choice is Marek's and ben's.
2. How long that wait was in our tests (bare-metal Qubes OS 4.3.2, this PR's package, a preload dropped by lowering
   `preload-dispvm-max` during its start; time from qubesd's "Removing excess qube(s)" log line to "Removing volume"):
   - 5.5 to 7 s in four runs where the preload was starting or activating when it was dropped;
   - about 14 s (13.7 s) in two runs where the preload first had to start its halted net qube.
   Without this PR (signed 4.3.55) the same drop deleted the qube at once and left it running untracked.
   Source: the proof page of the PR (already linked from the PR body), logs live/arm-C.log and live/arm-Cz.log:
   https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-C.log
   https://github.com/faycalbaklouti/qubes-os-security-lab/blob/477f53b4de0652acbab053a6eb91755f1cf4cdff/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/live/arm-Cz.log
3. The alternative, put as a question to them: if they would rather revert #1005's backport (for the stable upload)
   and backport the full set of start/kill/cleanup commits from #867 instead, I can prepare that backport for
   release4.3 and close this PR in favour of it.
4. Only if it helps them weigh the review cost (the writer may leave it out): on release4.3 the cancellation commits
   also need ben's "Clean return logic on transport success or failure" from #751 (main only). Without it, a
   `qvm-start` whose start is cancelled by a kill gets no answer at all (seen on the bare-metal 4.3.2 machine; an
   in-process check of release4.3's Admin API code shows why). Source: the same proof page, section "Why this patch
   and not the cherry-picks from main".

## Must not say

- Nothing about how we found the bug, the openQA triage, other runs, or our lab.
- No promise of dates; no "let me know"; no apology; no thanks-for-the-review formula.

## Last line, exactly

Written with AI assistance (test timings and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
