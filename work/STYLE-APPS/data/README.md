# Data behind the qubes-app-* style guides

All numbers in repos/*.md and FAMILY.md come from these files. Code was read at each repository's `main` on 14 Dec 2026 (the SHA is in `commit-stats.csv`, column `head`).

| File | What it holds | How it was made |
|---|---|---|
| `commit-stats.csv` | per repo: commits since 2024-12-14, subject length median and p90, prefix and body shares, trailers, authors, and the same for the last 150 commits | `scripts/commit_stats.py` over `git log --no-merges --since=2024-12-14` |
| `commits-<repo>.json` | the same per repo, plus every window subject with hash and author | `scripts/commit_stats.py` |
| `commits-window.csv` | one row per non-merge commit since 2024-12-14 (266 rows) | `scripts/commit_stats.py` |
| `commit-stats-norm.json` | the norm set (no version bumps, no AI or agent-style authors) per repo and for the family | computed from `commits-window.csv` |
| `commit-body-refs.json` | issue-reference lines and trailers found in 123 norm commit bodies | regex over commit bodies |
| `code-metrics.json`, `.csv` | per repo and language: line lengths, indentation, brace placement, quote style, docstring and annotation shares, `untrusted_` counts | `scripts/code_metrics.py` |
| `black-conformance.json` | per Python file: lines black 25.1 would change at `-l80` and `-l88` | `black -q -l <N> --diff <file>` |
| `untrusted-prefix-counts.json` | `untrusted_` identifiers per repo (tracked files, excluding `debian/`) | regex |
| `shellcheck-baseline.json` | shellcheck 0.9.0 (`-x -e SC1117`) findings per repo on `main` | shellcheck over every tracked sh/bash script |
| `ci-local-runs.txt` | local runs of each repo's CI commands on `main` (pylint, mypy, unittest or pytest, shellcheck, fuzz build) | the commands in `.gitlab-ci.yml`, run in a Python venv |
| `prs-<repo>.csv` | one row per PR: state, class, visible words, headings, bullets, folds, code blocks, issue reference, test note, review counts, size | `scripts/pr_stats.py` |
| `pr-stats.csv` | per-repo PR summary (merged norm medians and shares) | `scripts/pr_stats.py` |
| `family-pr-stats.json` | family-wide PR figures by class and period | computed from `prs-*.csv` |
| `openqa-bot-usage.json` | PRs with a qubesos-bot openQA summary, and maintainer CI commands | scan of PR comments |
| `classification.md` | who counts toward the norm, and the evidence for each excluded account | manual review plus `scripts/pr_stats.py` |

Visible words follow the description skill's D6 counter: `<details>` folds, fenced code, HTML comments and URL destinations are removed before counting.

The PR dataset itself (up to 200 most recently updated PRs per repository, with reviews, review threads and comments) was collected with the GitHub API on 14 Dec 2026 and is kept next to the other repositories' data; it is not copied here.
