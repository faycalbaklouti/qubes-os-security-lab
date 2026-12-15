# STYLE-SYNTH: summary

The two writing skills now carry the project's own style data. They include a guide for every one of the 162 QubesOS repositories, a reference set for PRs, issues, documentation, security texts and linguistic style, and a mechanical checker with tests. Nothing was installed, posted, pushed or mailed.

## Deliverables (this lane dir)

| Path | What it is |
|---|---|
| `skills/qubes-code-quality/` | SKILL.md (137 lines; first rule C0.0: read `references/repos/<repo>.md` before writing code), `references/repos.md` (index of all 162 repositories: family, languages, test and lint commands, guide), `references/repos/` (162 guides, each with Test, Lint, Reuse and Fixtures rows on top), `references/families/` (14 family guides) |
| `skills/qubes-description-quality/` | SKILL.md (159 lines; D0 calibrated on the linguistic profile; model line and disclosure as the user decided), `references/` (prs-qubes, issues-qubes, doc-style, security-writing, linguistics, examples, templates), `tools/` (the checker) |
| `tools/` | Symlink to `skills/qubes-description-quality/tools/`: `style_check.py`, `test_style_check.py`, `TEST-OUTPUT.txt`, `repo_style.json`, `dupdetect.py`, `detectors/`, `README.md`. The checker ships inside the skill, so installing the skill installs it |
| `WIRING.md` | The exact lines for both AGENTS.md files, the remote lane header, the judge-queue README, the seven rule files, the council skill, `ops/RESUME.md`, and a paragraph for judge briefs (not applied) |
| `CHANGES.md` | Every change in both skills with its evidence, the checker's rules, eight places where the data contradicts a standing rule (for the user), and proposed small edits to `qubes-maintainer-review` and `clear-human-communication` |
| `build/` | The scripts that generated the guides, families, index and references from the lanes' files (reproducibility only; they read the aws2 scratch copies) |

## The checker

`style_check.py --kind pr-body|issue|comment|reply|mail|commit-msg [--repo QubesOS/<name>] [--title "..."] FILE`, and `--kind shape --git <checkout> [--base REF] [--last-review ISO | --pr OWNER/NAME#N]` for a branch. It never fails on length: it prints the visible word count beside the repository's median, p75, p90 and reference sizes. FAIL (exit 1) covers these rules:

- folds without a `<summary>`
- the disclosure line last (comments use the parenthesised form with models), and the `Models used:` line on every issue and PR, right before it; model names nowhere else
- the `[kind:priority]` title tag
- internal vocabulary, folds included: lab qube and host name patterns, lane, audit and run IDs, internal paths, tool names, process words, "nested lab" and KSM outside timing claims, public IPv4 addresses, and a private denylist file
- the four security grounds in the first lines of a `sec` item
- headings in a QubesOS PR body; exactly the template headings on qubes-issues; bold-label lists, em dashes, emojis
- commit messages: subject length per repository, final period, title tag, blank second line, `Co-authored-by` for a tool or model, bare `#N` issue references, `Signed-off-by` in anonymous mail patches
- the shape check's `test-ratio` and `review-gap` (24 h)

Warnings: the first sentence naming code, prefix and case habits, `Fixes:` with a colon, the shape check's copy and size findings, and every finding of the linguistic detectors (span, construction, rewrite).

Tests (`tools/TEST-OUTPUT.txt`): 50 passed and 1 skipped under the system Python, which has no spaCy (the linguistics test skips); 51 passed with spaCy 3.8; the vendored detector tests give 175 passed. A mutation check switched off each of nine rules in turn, and every time at least one test failed.

## Who wrote what

Every file in this lane was written by Claude Opus 5.5: both attempts' transcripts show only `anthropic/claude-opus-5-5` (47 and 85 assistant messages, no refusal fallback). The 158 code-family guides are normalized versions of the family lanes' guides. The four documentation-repository guides were written here from the repositories and the PR data. `tools/detectors/` and `tools/dupdetect.py` are copied unchanged from the linguistics and #999 root-cause lanes. No subagents were started. No council was run because nothing here is sent to another project. No PR, issue, comment, mail or patch was prepared, so the duplicate check and the stop on non-security submissions don't apply.

## Gaps and limits

- `qubes-core-admin.md` is 127 lines (target about 120); the other 161 guides are under 120.
- Thin data is stated in the guides concerned: 7 app repositories use whole-history figures, 2 desktop repositories have too little review history, 16 repositories have no PRs (the checker uses project-wide sizes), and 15 userland repositories had no commits in the two-year window. No family lane ended blocked; the only uncovered repositories were the four documentation repositories, covered here.
- The checker's patterns necessarily encode the naming schemes they ban (generic forms such as `perf\dbm`); exact private strings such as lab IP addresses belong in the `STYLE_CHECK_DENYLIST` file, which WIRING.md section 0 asks the orchestrator to create outside every repository.
- The linguistic warnings need spaCy where the checker runs; WIRING.md section 0 has the install line.
- `--kind shape --pr` (GitHub API) is untested here; `--last-review` is tested.

## Verify

```
ssh aws 'cat /srv/qubes-lab/runs/completion-20261212/STYLE-SYNTH/STATUS; ls /srv/qubes-lab/runs/completion-20261212/STYLE-SYNTH/skills/qubes-code-quality/references/repos | wc -l'
cd skills/qubes-description-quality/tools && python3 -m pytest -q test_style_check.py
```
