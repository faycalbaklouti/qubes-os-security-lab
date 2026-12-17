# Review-response sweep lanes (12 Dec)

Why: ben on qubes-devel (msg06014): "if you have to choose between opening new PRs or fixing PRs that were reviewed, prefer PRs that were already submitted. This way, PRs do get merged, instead of accumulating." Rule 7e (palainp): after a maintainer review, redo the maintainer-view review, then push one considered revision with a short reply (no fixed wait since 14 Dec).

Skills: `qubes-code-quality` (C6 for the revision, C8 before queueing) and `qubes-description-quality` (D5.2 for the reply, D6 before queueing).
Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` `--kind shape --last-review <time of the review>` on the revision and `--kind reply` on the reply; a review-gap FAIL means the item waits.

For every open PR (and issue) by `faycalbaklouti` in your repo set (GitHub API, token `/home/user/ghub`, read-only GETs):
1. Read the PR, all reviews, review comments, issue comments, CI status (`/commits/<head>/check-runs` and `/status`) and mergeability. Classify:
   - (a) a maintainer asked for a change,
   - (b) a maintainer or user asked a question we haven't answered,
   - (c) a CI failure caused by our change (check that `main` itself passes the same job, and that the failure isn't an infrastructure error),
   - (d) a merge conflict with the base branch,
   - (e) the maintainer rejected, closed or redirected something,
   - (f) nothing pending.
2. (a), (c), (d): redo the maintainer-view review (read the repo as a whole, smallest general fix), prepare ONE revision squashed into the commits it fixes and force-pushed once (maintainers ask for amended commits, and fix-up commits survive in 6 of 4,778 merged PRs; agent decision of 14 Dec after the user did not answer; the user can reverse it with one line) (no force-push unless the maintainer asked for a rebase or the PR has a single commit that must be replaced), test it end to end like the original proof (private lab recipe in `ISSUE-FIX-RULES.md` section 3, or bare metal under the host locks), publish the proof update with `publish_and_push.py`, and queue a `pr-revision` manifest in `JUDGE-QUEUE/items/` with the bundle/branch, the exact push command and a short reply text.
3. (b): draft a short factual reply in plain prose (lead with the answer, `Written with AI assistance (<steps and models>).` last) and queue a `reply` manifest. Don't answer things the PR body already answers; point to the line instead.
4. (e): record it and do nothing else. Never argue.
5. Commit author for any new commit: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned (the judge signs with C639016166787AC6).
6. Write `sweep.md` in your lane dir: one row per PR/issue with the class, the evidence (link to the comment or check run) and the action queued.

Never post on GitHub, mailing lists or Matrix yourself. Skip unrelated repos (`boykopovar/*`, `dfmbrollins/*`, `flightlessmango/*`). Skip the Mirage revisions already queued as `MV2-*` and items already in `JUDGE-QUEUE/items`, `held/` or `done/` (check first).

Final message: counts per class, the list of (a)-(d) items with queued manifest paths, and anything that needs the user.
