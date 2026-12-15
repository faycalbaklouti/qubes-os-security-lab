# Who counts toward the norm: PR and commit classification

Each PR in the 14 Dec 2026 dataset was put into one class. The rules are in `scripts/pr_stats.py` (`classify()`); per-PR results are in `prs-<repo>.csv`, column `class`.

| Class | Rule | PRs |
|---|---|---|
| team | GitHub association MEMBER or OWNER, or one of ben-grande, marmarta, HW42, DemiMarie (Qubes team without the public flag) | 319 |
| human | any other human account | 119 |
| agent-style | undisclosed submissions with visible agent tells (below) | 25 |
| ai | known AI account (hippalectryon-0) or a disclosure in the body ("Written with AI assistance", "Generated with Claude Code", "AI usage disclosure", "AI-assisted", "I used Claude ...") | 13 |
| ours | faycalbaklouti | 7 |
| bot | bot accounts and the deleted-user placeholder `ghost` | 1 |

The norm uses team and human only. agent-style, ai, ours and bot are counterexamples. Maintainers' review comments on those PRs are still used, because they are the maintainers' words.

## Agent-style accounts and the evidence

- **Jayant-kernel** (22 PRs in qubes-app-linux-pdf-converter, 1 in split-gpg2, 1 in img-converter). Bodies share one template: a "Validation:" or "Tested with:" list of local commands (`python -m py_compile ...`, `python -m pylint ...`, `git diff --check`) in 15 or more PRs; a literal `\n\n` in the body of pdf-converter #52; "I could not build the man pages locally in this Windows shell" (#52, #56). Every commit subject carries a `pdf-converter:` prefix, which the maintainers never use. Their 25 commits in pdf-converter (plus 1 in split-gpg2) are excluded from the commit statistics. marmarek mentions a GSoC application on #44, so the code may well be the student's own work; only the text is excluded as a norm.
- **alex-mazzariol** (qubes-app-u2f #41, merged). Bold section labels ("**Motivation**", "**Changes**", "**Notes**"), "The refactor is intentionally minimal and avoids broader changes", "Happy to adjust if there is a preferred compatibility approach"; commits such as `fix: test coverage (both patch and overall)`. The 5 commits are excluded.

## Disclosed AI-assisted PRs

- hippalectryon-0: 9 PRs across gpg-sign, snapd-helper, thunderbird, split-gpg, split-gpg2, usb-proxy, img-converter and u2f. Their 8 commits (author name `hippalectryon`) are excluded from the commit statistics.
- arkenoi, u2f #42 ("Generated with Claude Code").
- legoktm, split-gpg #115 ("AI usage disclosure: I used Claude 5 Opus to prep and review this"). The body is human-written and short; it is excluded only to keep the norm free of AI-assisted work.

## Commit statistics

The norm set for commits (`commit-stats-norm.json`) leaves out `version X.Y.Z` commits, merge commits, and the authors `hippalectryon`, `Jayant-Kernel`/`Jayant-kernel` and `Alex Mazzariol`. It covers 168 of 266 non-merge commits since 2024-12-14.
