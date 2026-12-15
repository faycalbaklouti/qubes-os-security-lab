# STYLE-PROSE-PRS: summary

Qubes developers write much shorter PR descriptions than our skill allows, and they put the explanation in the commit message. The norm set has 4630 merged PRs by 22 maintainers and 127 regular contributors, with no AI disclosure. Its non-empty descriptions have a median of 15 visible words (p75 34, p90 66), and 23% of bodies are empty. 1% use headings and none use folds. 41% just repeat the commit message. Other contributors' merged AI-assisted PRs run 89/152/214 words; ours run 491/544/594, with folds in 80%.

## Deliverables (this directory)

| File | What it is |
|---|---|
| `PRS.md` | The guide (239 lines): lengths and structure by group and by repository (56 repositories with their own budget), commit messages, maintainers' review requests with counts, precision and links, replies and revisions, security wording, AI-assisted PRs compared, five model PR descriptions and three model replies |
| `PROPOSED-CHANGES.md` | Replacement text for D2, D5 and D6 and the section 0 baseline of `qubes-description-quality`, each rule with its evidence, and the per-repository budget table |
| `data/` | Per-PR, per-commit, per-comment and per-reply tables, `summary.json`, the hand-judged precision samples, the four scripts and a README with definitions and limits |

## What changes in the skill, and why

- The skill's baseline is wrong. Its "median of 190 visible words for merged QubesOS PRs" is the median of our own eight merged PRs (`FEEDBACK-ANALYSIS.md` section 2), not the project's.
- Budgets drop from 150/250 to per-repository values: the repository's author-balanced p75/p90 plus 30 words for our verification sentence and disclosure line. Most repositories get 60-90 words as the target and 100-130 as the limit; qubes-core-admin gets 90/180; unlisted repositories get 70/100. A 68-word AI-assisted PR was praised as "perfectly concise" (qubes-manager#470).
- Lists are allowed for several separate changes or open questions. Headings stay out.
- Verification becomes one sentence. Only 4% of the project's bodies mention testing at all, because openQA covers it. The folds stay, as the user decided.
- New D2.8 rules for commit messages: maintainers ask for the reason in the commit (134 comments, 9 of 10 sampled are real requests). The data shows a 37-character subject, a 1-4 line body and the issue line last. A bare `QubesOS/qubes-issues#N` line is the project's form for an issue the commit relates to but doesn't close.
- Replies go in the review thread they answer, at most 30 words there and 60 at top level. Regular contributors write 19 words in threads at the median; ours run 76 overall. Authors amend and force-push: review fix-up commits survive in 6 of 4778 merged PRs.
- No unsolicited reviews on other people's PRs. Ours on qubes-core-vchan-xen#48 was called "really hard to read".

## Decisions for the user (PROPOSED-CHANGES.md section E)

1. Disclosure wording. marmarek asked for "just a sentence saying it was used, preferably with info what was done with AI and what manually" (qubes-desktop-linux-manager#338). The proposal keeps `Written with AI assistance.` and adds one honest clause on what the AI did. This changes AGENTS.md rule 7, so it needs a yes.
2. Release clause. Only 4% of project PRs name a release branch. The proposal names one only when a backport is wanted; this also touches `qubes-maintainer-review` 0b.8.

## Limits

- Commits are the first five of each PR.
- Review-group counts are keyword matches and should be read as upper bounds. Each row shows how many of ten random matches were real requests (4 to 9 of 10).
- Reply hours stand in for revision speed, because push times were not collected.
- Undisclosed AI use is caught only where a maintainer said so; four accounts were flagged that way and are kept out of the norm.

## Submissions

None prepared or queued. This lane writes internal guidance only, so the duplicate check didn't apply. There are no proof-for-publish folders and no judge items.
