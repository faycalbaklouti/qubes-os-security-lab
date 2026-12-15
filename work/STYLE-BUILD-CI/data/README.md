# Data behind the build, CI and test family guides

All numbers in `repos/*.md`, `shared/template-content.md` and `FAMILY.md` come from these files.

| File | Content |
|---|---|
| `commit-stats.json`, `commit-stats.csv` | Per repository: window A = default branch `git log --since=2024-12-14 --no-merges`; window B = last 150 non-merge commits of the active branch, added when window A had fewer than 30 commits (`origin/release4.2` for qubes-gentoo, `origin/release4.1` for qubes-rpm, `origin/trixie` for qubes-template-whonix, `HEAD` otherwise). Subject length median/p90, prefix share and top prefixes, case after the prefix, final period, body share and length, issue-reference forms, signed share (`%G?` not `N`), files and changed lines per commit, merges and who made them, authors. |
| `commits.csv` | One row per commit in both windows: sha, author, date, signed, subject, body lines, files, changed lines, and an `excluded` reason. |
| `issue-reference-forms.json` | Counts of `Fixes`/`Closes` lines with and without a colon, bare `QubesOS/qubes-issues#N` lines, and `Fixes: <sha>` follow-ups in window A across all 18 repositories. |
| `builderv2-cochange.json` | qubes-builderv2: how many commits touching `qubesbuilder/*.py` also touch `tests/`, tests-only commits, `config.py` commits with README changes. |
| `pr-stats.json`, `pr-stats.csv` | Per repository, from the PR dataset: classes of authors, merged PRs by maintainers and regular contributors, visible-word median/p75/p90 (overall, maintainers, outside contributors), shares of empty bodies, headings, bullets, code blocks, `<details>`, images, issue references, test notes, days to merge, size, commits per PR, title prefix share, maintainer review states. |
| `prs.csv` | One row per PR (992): number, URL, state, author, class, dates, visible words, size, structure flags. |
| `family-pr-summary.json` | Pooled figures for the 840 merged PRs by maintainers and regular contributors, plus our own six open PRs in this family. |

Method notes:
- Excluded from the norms: bots (`qubesos-bot`, dependabot, renovate, github-actions), our account, the AI account (`hippalectryon`, `hippalectryon-0`), the `anon` commit identity, the `Your Name <you@example.com>` placeholder, and PRs whose body or commits disclose or show AI generation ("Written with AI assistance", "AI assistance was used", "Generated with ..."). They are kept in the files with their class so they can serve as counterexamples.
- Maintainers: logins `marmarek`, `marmarta`, `fepitre`, `ben-grande`, `omeg`, `adrelanos`, `ArrayBolt3`, `DemiMarie`, `andrewdavidwong`, `rustybird`, `unman`, `zpaw`, `piotrbartman`, `kalkin`, `woju`, or GitHub association MEMBER/OWNER/COLLABORATOR (the association alone understates roles).
- Visible words: the counter of `qubes-description-quality` D6 (HTML comments, `<details>` blocks, fenced code and URL targets removed, then `\b\w[\w'-]*\b` tokens).
- Prefix: a subject starting with `name:` or `name, name:` without spaces in the name (`R4.3, devel:` counts).
- The PR dataset holds up to the 200 most recently updated PRs per repository (qubes-builderv2 and qubes-builder reach that cap); it was collected by the orchestrator on 2026-12-14. qubes-template-kicksecure has no PRs in it.
