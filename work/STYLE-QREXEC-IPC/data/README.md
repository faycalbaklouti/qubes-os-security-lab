# data/ for the inter-qube style guides

Computed 14 Dec 2026 from anonymous blob-less clones of the eight repositories (default branch) and the PR dataset collected the same day (`STYLE-DATA-20261214/prs/<repo>.jsonl`, one JSON object per PR).

Files
- `repo-summary.csv`: one row per repository with the headline commit and PR numbers used in the guides.
- `commit-stats.json`: per repository, `git log --since=2024-12-14 --no-merges` statistics. `change_commits` = all non-version commits; `norm_change_commits` = the same without bots, our own account (faycalbaklouti), hippalectryon-0 and the AI-assisted contributor Boris Nagaev (starius on GitHub); `norm_change_prose_body` counts bodies without trailer-only lines. `all_time_*` keys hold full-history numbers for repositories with a thin window (vchan-socket, rpm-oxide, gui-common).
- `commits/<repo>.csv`: every non-merge commit in the window (sha, date, author, subject length, subject, body lines, version-bump flag).
- `pr-stats.json`: per repository, PR description statistics for merged PRs by human authors (all time, since 2023-01-01, since 2024-12-14, MEMBER vs non-member authors), closed-unmerged PRs, and our own or AI-marked PRs as counterexamples; title conventions, days to merge, and how often the body repeats the first commit message.
- `family-stats.json`: pooled numbers across the family, the list of our own and AI-marked PRs, maintainer comment lengths, and counts of recurring review requests.
- `maintainer-comments.jsonl`: every review, inline and issue comment by a maintainer or regular reviewer on someone else's PR (842 comments), with its PR link.
- `style-metrics.json`: measured formatting per repository (indentation, line lengths, brace placement, quote style, annotations).

Method
- Visible words: the `qubes-description-quality` D6 counter (fenced code, `<details>` blocks and URL targets removed), with HTML comments also removed.
- PR classes: `bot` (dependabot and similar), `own_or_ai_account` (faycalbaklouti, hippalectryon-0), `ai_marked` (body or commit mentions `Assisted-by:`, `LLM-assisted`, `Written with AI assistance`, `Claude Code` and similar), `human` (everything else). Norms use `human` only.
- Headings are counted outside code blocks. "Body = commit message" means the PR body equals, contains or is contained in the first commit's body after whitespace normalization.
- Review request counts come from regular expressions checked by hand; the guides cite the individual comments by PR number.
