# SUMMARY: RESUBMIT-CODE-core-admin-linux-w2

Lane run by Claude Opus 5.5 (the writer gate chose Opus 5.5 because Fable 5.2 was unavailable). Rules applied: the 14 Dec rules as code author, the skills qubes-code-quality, qubes-description-quality, clear-human-communication and qubes-submission-council, and the repository guide qubes-core-admin-linux.md. Nothing was pushed, posted or mailed.

| PR | Keep or rewrite | Diff before and after (against the base) | Tests | Proof | Queue item |
|---|---|---|---|---|---|
| [#250](https://github.com/QubesOS/qubes-core-admin-linux/pull/250) | Not handled here: duplicate of the revision by lane RESUBMIT-CODE-core-admin-linux, which the orchestrator asked to rebase #250 | Before: 4 files, 177+ 54- (head c8d37420); after: unchanged by this lane | Local prototype only, never queued: CI lint, mypy and 50 tests pass; the 5 new tests fail on main, pass on the prototype, fail when reverted | Real update feeds for that lane: PR-250/HANDOVER.md, PR-250/feeds/ | None. Reason: duplicate work (PR-250/DECISION.md) |
| [#251](https://github.com/QubesOS/qubes-core-admin-linux/pull/251) | Keep the code and tree; new commit message (tool trailer dropped, present tense, no possessive on a program name) | 1 file, 4+ 1- before and after (same tree 5ba87bf2) | The repository has no tests for dracut hooks. No-hostonly dracut 103 initramfs, three arms: stock and revert keep only the last device list, the PR keeps both, 6 other command lines unchanged. 12 Dec: hostonly initramfs and dom0 reboot | /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-linux-w2/proof-for-publish/QubesOS__qubes-core-admin-linux__251-nohostonly (new) and the 12 Dec permalink | JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-linux-w2-251.json (pr-revision, commit 32b4331d, tree 5ba87bf2) |
| [#253](https://github.com/QubesOS/qubes-core-admin-linux/pull/253) | Withdraw: close with one comment, push nothing | Before: 4 files, 150+; after: no diff (PR closed) | None needed (no tree ships) | The 12 Dec permalink stays; PR-253/TRACKER-NOTE.md keeps the finding | JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-linux-w2-253-withdraw.json (pr-withdraw) |

## Reasons, in short
- #251: the hook that reads the option is the only place changed; it reuses dracut's `getargs` and the existing list handling, and the shape round found nothing to delete. Only the commit message broke the rules.
- #253: the cause of QubesOS/qubes-issues#11373 has its own PR (QubesOS/qubes-core-admin#1016), and a higher ceiling would only hide the symptom. No user reported the limit. The change sets one value from three places, and one of them overrides an administrator's explicit setting. Most of its code was written by Gemini 4 Carbon.
- #250: two lanes holding one PR would end in two force-pushes. The other lane is further along on the same design (it inlines `_parse_progress()`), so this lane stopped and handed over its measurements.

## Council records
- RCALW2-251: round 1 plan, incomplete (GPT 6.3 Astra only, 1 blocking point answered); round 2 shape on tree 5ba87bf2, clean: GPT 6.3 Astra ship, Gemini 4 Neon ship, Gemini 4 Carbon timed out (not done).
- RCALW2-253: round 1 plan, clean: GPT 6.3 Astra and Gemini 4 Neon chose withdrawal; Gemini 4 Carbon timed out. No shape round, since no tree ships.
- RCALW2-250: round 1 plan, incomplete (Astra only); stopped there because of the duplicate.
- Files: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCALW2-<n>/`, with every round's SUMMARY.md and RESPONSES.md.

## Who wrote what
- #251: code by Claude Opus 5.5 (10 Dec, attribution record), kept unchanged; new commit message, decision, facts, push steps, bundle, harness and proof README by Claude Opus 5.5 (this lane); reviews by Gemini 4 Carbon and Claude Opus 5.5 (10 Dec), GPT 6.3 Astra and Gemini 4 Neon (this lane's council). The body on the PR was last edited by Gemini 4 Carbon, so the prose step writes it again from FACTS.md.
- #253: commit mostly by Gemini 4 Carbon (attribution record); decision, facts and tracker note by Claude Opus 5.5 (this lane); critique by GPT 6.3 Astra and Gemini 4 Neon. The closing comment is to be written by the prose step from FACTS.md.
- #250: code by Claude Opus 5.5 (10 Dec); this lane's plan, hand-over and measurements by Claude Opus 5.5.

## For the orchestrator
1. #250 is in both this lane's brief and, by your request, in lane RESUBMIT-CODE-core-admin-linux. This lane queued nothing for #250; please keep it with that lane. PR-250/HANDOVER.md has facts for its three open council points (real feed sizes, whole percents in the GUI, the GUI total at the end).
2. #253 uses kind `pr-withdraw`, like the queued RESUBMIT-CODE-core-admin-w2a-1007-withdraw and -1010-withdraw items. That kind is not in the executors' list, so a judge or you would have to carry it out: one comment written by the prose step, then close the PR.
3. No maintainer asked for anything on these PRs, so there is no reply.txt and no `reply_file`.
4. Both texts (the #251 body and the #253 closing comment) are left to the prose step, as the brief says.
5. Missing data: the anonymous GitHub API was rate-limited at 14:50 UTC, so the search for user reports about the gntalloc limit used the web page, which showed snippets without numbers (FACTS.md of #253).

## Lab use
No VM, qube, lock or dom0 package change on any host. Only podman containers with `--rm` on aws2: the CI image (removed), dracut 103 on Fedora 41, and the real-upgrade feed runs.
