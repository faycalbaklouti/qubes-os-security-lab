# FACTS: QubesOS/qubes-builderv2#273 (withdraw)

For the judge and anyone rewriting the closing comment. The comment that goes out is `close-comment.txt`; nothing else is posted, and the PR body and title stay as they are.

| # | Fact | Source |
|---|---|---|
| 1 | fepitre opened QubesOS/qubes-builderv2#275 "Installer template signatures" on 14 Dec 13:14 UTC; its body says "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/273" and "Closes https://github.com/QubesOS/qubes-issues/issues/11391". | anonymous API `pulls/275`, 15 Dec 13:45 UTC |
| 2 | #275 is open and not merged; head `7821487e`, two commits on `12fc331`. | API and `git ls-remote`, 15 Dec 15:20 UTC |
| 3 | `main` is `12fc331` (1 Dec): the fix isn't merged. Never say it is. | `git ls-remote` |
| 4 | qubes-issues#11391 is open again: fepitre closed it by mistake on 14 Dec 12:49 UTC (a commit in his fork) and reopened it on 15 Dec 10:05 UTC. Don't touch it. | issue timeline |
| 5 | #273 has no review and no comment by a person (only Codecov); its head `988b6b6a` is unchanged. | API, `git ls-remote` |
| 6 | Our proof stays in the tracker: `proofs/QubesOS__qubes-builderv2__273/`. | tracker checkout |
| 7 | The comment: one sentence, "I'm closing this in favour of #275.", then `Written with AI assistance (decision and text by Claude Opus 5.5).` (style-check: 0 failures, 0 warnings). | `close-comment.txt` |

The judge's steps: re-read #273 and #275 just before closing; if a person commented on #273 after 15 Dec 15:20 UTC, or #275 was closed without merging, stop and hold the item with that reason. Otherwise post the comment and close #273 (no merge, no branch deletion needed).
