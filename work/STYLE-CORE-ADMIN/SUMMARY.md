# STYLE-CORE-ADMIN summary

All five guides are written, plus FAMILY.md with 19 proposed corrections to the installed skills. All five PR datasets arrived during the run, so nothing is missing. Nothing was posted, pushed or queued: this lane prepared no PR, issue or mail, so the duplicate check does not apply.

## Coverage

| Repository | Guide | Code read at | Human commits analysed (since 2024-12-14) | PR data | Merged human PRs |
|---|---|---|---|---|---|
| qubes-core-admin | `repos/qubes-core-admin.md` | e4f81ba169bc | 500 (+93 excluded) | 200 PRs, complete | 58 |
| qubes-core-admin-client | `repos/qubes-core-admin-client.md` | 9bd168a0688e | 238 (+90 excluded) | 200 PRs, complete | 96 |
| qubes-core-libvirt | `repos/qubes-core-libvirt.md` | 7f449469129c | 14 (+1 excluded) | 57 PRs (all), complete | 43 |
| qubes-core-admin-addon-whonix | `repos/qubes-core-admin-addon-whonix.md` | cc2b3689c8e0 | 26 | 32 PRs (all), complete | 28 |
| qubes-core-admin-addon-kicksecure | `repos/qubes-core-admin-addon-kicksecure.md` | a889f1999fff | 10 (whole history: 11) | 3 PRs (all), complete | 3 |

The core-admin dataset was complete when the lane started (11:39 UTC); client (11:47), libvirt (11:53) and both add-ons (12:00) arrived during the run and were analysed after the code and git work. Each guide has the nine required sections, and every section is under 40 lines.

## Main findings

1. PR descriptions here are much shorter than the general skill allows. Merged human PRs have a median of 37 visible words (core-admin), 20 (client), 6 (libvirt), 12 (Whonix add-on) and 30 (Kicksecure add-on); none of the 228 uses a `<details>` fold, and 2% use headings. Our 37 PRs in this family have a median of 504-541 words. The guides set per-repo targets (30-60 words) and limits (60-120), and FAMILY.md item 1 gives the replacement text for the description skill.
2. About 70% of commit subjects carry no prefix; the default is a capitalized imperative sentence, with `tests:` as the main prefix. AI-assisted commits in core-admin are 82% prefixed, which makes over-prefixing a visible tell.
3. Only `Fixes QubesOS/qubes-issues#N` without a colon is read as a fix by the builder's issue notifier (qubes-builderv2-github `notify_issues.py:45-50`); `Fixes: <url>` only counts as a mention.
4. Maintainers merge with merge commits, never squash for contributors (it would break signatures), and ask contributors to squash review fixes. This conflicts with the "one revision on top, no force-push" rule in `qubes-code-quality` C5.2 and in `REVIEW-RULES.md` section 2 (FAMILY.md item 6). The orchestrator owns REVIEW-RULES.md and should decide on that change.
5. libvirt upstream declines AI-generated contributions, and Marek wants qubes-core-libvirt patches accepted upstream, so a libvirt C patch from us has no path to merge (FAMILY.md item 7).
6. qubes-core-admin-client runs no formatter in CI and is half converted to black; Marek wants black only in separate commits on files no open PR touches. Its package build fails when a CLI option lacks manpage text (`qubesadmin/tools/dochelpers.py:153`).
7. Only Marek bumps versions and changelogs (72 of 73 version commits across the five repos); PRs target `main` and he cherry-picks to `release4.3`.

## Files

- `repos/<repo>.md`: one guide per repository (5 files).
- `FAMILY.md`: shared practice, differences, and corrections to `qubes-code-quality` (SKILL.md and references/repos.md) and `qubes-description-quality`, each with evidence and replacement text.
- `data/`: `commit-stats-<repo>.json`, `commits-<repo>.csv`, `merges-<repo>.json`, `pr-stats-<repo>.json`, `prs-<repo>.csv`, `code-idioms-<repo>.json`, `trailers-per-author.json`, `new-defs-annotations.json`, `family-pr-words.json`, `our-prs-in-family.json`, `review-categories-core-admin-client.json`, `maintainer-comments-core-admin-client.json`, `ci-comment-commands.json`, `verified-quotes.json` (every quote in the guides, checked verbatim), and `scripts/` (the commit, idiom and annotation scripts; set `REPOS_DIR` and `OUT_DIR`).

## Method and limits

- Norms come from maintainers and regular human contributors. Excluded and counted separately: hippalectryon-0 (including its `anon <@>` commits), bhuvan-somisetty, every PR whose body discloses AI use (marmarta's core-admin #887 kept, since its notice says no code was generated), our account faycalbaklouti, and bots. Maintainer comments on excluded PRs still count as evidence of what maintainers ask for.
- PR data is the orchestrator's GitHub API collection: the 200 most recently updated PRs for core-admin and the client (so it reaches back to 2017-2020 for some older but recently updated PRs), all PRs for the other three. I made no GitHub API calls.
- Review requests were grouped by keyword over 1045 maintainer comments (core-admin and client) and 137 more in the other three repos, then read by hand; the counts in the guides are keyword counts and are labelled as such.
- I read code, configs and history; I did not run the repositories' test suites, since nothing here depends on a test result.
- `qubes-core-admin`'s test runner moved to pytest in Nov 2026 in a commit from an AI-assisted account; the guide describes the runner as it is but uses no commit from that account as a style example.
