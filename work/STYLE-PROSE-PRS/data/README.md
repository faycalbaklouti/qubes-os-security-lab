# Data behind PRS.md and PROPOSED-CHANGES.md

Collected 14 Dec 2026 from the GitHub API: for each of the 162 QubesOS repositories, up to the 200 most recently updated pull requests, with body, the first five commits, reviews, review threads, comments and each author's association (`STYLE-DATA-20261214/prs/<repo>.jsonl`). 146 repositories have PRs.

## Files

| File | What it holds |
|---|---|
| `summary.json` | Every group statistic quoted in PRS.md: description lengths and structure, commit messages, review totals and groups, replies, security PRs, length outcomes, GUI screenshots, fix-up commits, roles |
| `repo_stats.json`, `repo_stats.csv`, `repo_table.md` | One row per repository: norm-set lengths, structure rates, top-author share, proposed budget |
| `pr_features.csv` | One row per PR: role, AI flag, state, visible words, headings, lists, folds, code blocks, images, issue references, test presentation, merge time, first maintainer response |
| `commit_features.csv` | One row per commit (first five per PR): subject length and form, body length, trailers, issue line |
| `maintainer_comments.csv` | One row per maintainer comment on someone else's PR, with its request groups and a 240-character excerpt |
| `author_replies.csv` | One row per PR-author reply after a maintainer comment: words, form, hours after the maintainer, what the maintainer did next |
| `security_prs.csv` | PRs that mention a QSB, XSA, CVE, attacker, untrusted input or "not a security issue" |
| `review_precision_samples.csv` | Ten random comments per review group, each judged by hand as a real request of that kind (1) or not (0) |
| `prsfeat.py`, `prsreview.py`, `report.py`, `write_docs.py` | The scripts |

## Definitions

- Maintainers: merged a PR in the data, or have MEMBER, OWNER or COLLABORATOR association on any QubesOS repository in the data, plus ben-grande (his organisation membership is private). 22 accounts, listed in `summary.json`.
- Regular contributors: other humans with at least two merged PRs that carry no AI disclosure.
- Norm set: merged PRs by maintainers and regular contributors without AI disclosure.
- AI-assisted: an AI disclosure in the body or commit messages, an AI account (hippalectryon-0, benma-agent), or an author a maintainer told, on any PR in the data, that AI use looked undisclosed (detected by `prsfeat.FLAG_RX`; four accounts).
- Excluded from every norm: bots, faycalbaklouti, deleted accounts ("ghost").
- Visible words: the skill's D6 counter (no `<details>`, fenced code or link targets) with HTML comments removed.
- Budgets: the repository's p75 and p90 of non-empty norm bodies, with no author above a third of the weight, plus 30 words; floor 60/100, cap 150/200; repositories with fewer than 15 non-empty norm bodies use the overall value.
- Reply hours: time from the maintainer comment just before the reply to the reply. Push times are not collected, so this stands in for revision speed.

## Reproduce

```
python3 report.py STYLE-DATA-20261214/prs out/
cp review_precision_samples.csv out/
python3 write_docs.py out/ docs/
```

`write_docs.py` reads the precision samples from the output directory, so copy that file there first.

## Limits

- Commits are the first five of each PR, so later commits of large PRs are not measured.
- Review groups come from keyword rules; the precision samples show how many matches are real requests. Treat the counts as upper bounds.
- Undisclosed AI use is only caught when a maintainer said so on a PR in the data.
- The 200-PR window reaches back years in quiet repositories and only months in busy ones.
