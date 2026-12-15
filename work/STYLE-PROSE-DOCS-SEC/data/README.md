# Evidence files for DOCS.md, SECURITY-WRITING.md and PROPOSED-CHANGES.md

Inputs: anonymous clones of QubesOS/qubes-doc (`43dfee9c`), qubes-secpack (`808dbca8`), qubes-posts (`2d348003`) and qubesos.github.io (`43374c86`), read on 14 Dec 2026. PR and issue data came from `/srv/qubes-lab/runs/completion-20261212/STYLE-DATA-20261214/` (`prs/qubes-doc.jsonl` 200 PRs, `prs/qubes-secpack.jsonl` 104, `prs/qubes-posts.jsonl` 168, `prs/qubesos.github.io.jsonl` 200, `issues/qubes-issues.jsonl` 2000), not copied here.

| File | Contents |
|---|---|
| `qsb-sections-2020-2026.jsonl` | QSB-057 (11 Jun 2020) to QSB-129, 73 bulletins: date, title, User action, Summary, Impact, Affected systems, Discussion, Technical details, Credits, and the secpack URL |
| `xsa-not-affected-reasons-2026.json` | the 40 one-line "does not affect" reasons from the 2026 "XSAs released" posts, with counts |
| `qubes-doc-review-comments.jsonl` | 533 comments since 2023 on qubes-doc PRs by someone other than the PR author (no bots, no PGP-signed approvals, at least 25 characters) |
| `qubes-secpack-review-comments.jsonl` | 34 such comments on qubes-secpack PRs since 2019 |
| `doc-pr-stats.json` | human qubes-doc PRs since 2024: body length, issue references, images, commit subject length and first words, mergers, reviewers |
| `doc-term-counts.json` | glossary terms against legacy names across 194 qubes-doc pages, code blocks excluded |
| `docbuild/` | `doc-build.sh` (the Read the Docs PR build commands), `build.log` (exit 0, no warnings on `main` 43dfee9c), `lint.log` (sphinx-lint, 122 findings) |
| `submissions-snapshot.md` | the tracker's submissions list as of 14 Dec 05:45 UTC |
| `ours-sec-issues.json`, `ours-sec-prs.json` | bodies and non-author comments of our 20 security-tagged qubes-issues and 18 `[sec:*]` PRs |
| `ours-sec-issues-scored.json`, `ours-sec-prs-scored.json` | per item: attacker word in the first two sentences, configuration scope stated, code identifiers in the title or sentence 1, word count |

Definitions used in the counts:

- "Human" PRs exclude bots, `faycalbaklouti` (our account) and `hippalectryon-0` (another AI-assisted account). Maintainers' comments on that account's PRs are kept as evidence of what reviewers ask.
- Attacker regex: `\b(malicious|compromised|attacker|untrusted|whoever|any qube|a qube can|qube that)\b` (case-insensitive). Scope regex: default install, configuration or setup, "by default", opt-in, "only users/systems/setups", "rarely used", "affected". Code regex: `name()`, a source file name, a backticked span, `_name_`, or an all-caps token of 4 or more characters. These are approximate; read the bodies before relying on one item's score.
- QSB word counts cover the full plain text of QSB-057 to QSB-129, 42,951 words.
