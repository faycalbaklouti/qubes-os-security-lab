# data/ for DUP-999-ROOTCAUSE

Everything here was produced read-only on 14 Dec 2026: GET requests to the GitHub API, read-only SQL on the two OpenCode databases, and `git log`/`git show` on the lab host. No file holds a token, key, IP address or instance ID.

## Scripts

| File | What it does |
|---|---|
| `dupdetect.py` | Line-based clone detector for a PR's file list (the JSON of `/pulls/N/files`) and the changed files at the PR head. Its docstring defines the metrics. |
| `measure_prs.py` | Reads a list of PRs from GitHub and writes the detector results for each. `measure_prs.py <token-file> prs_selected.json out.json` reproduces `prs_measured.json`. |
| `shape_check.py` | The end-of-task gate proposed in INSTRUCTIONS.md section 5. `shape_check.py <token-file> <owner/repo> <number>` for a PR, or `<fork> <base...head>` for a branch that is not posted yet. Exit 0 pass, 1 fail, 2 could not run. |

The three need only Python 3 and each other. The token file is read by the script and sent in the Authorization header; it is never printed or stored.

## #999 itself

| File | Content |
|---|---|
| `pr999_heads.csv`, `pr999_heads.json` | The seven heads: size, added code lines, copied lines, largest copied block, how often the expiry test and the loops over the rules appear, the copied blocks of v1, v5 and v7 with line ranges, and the line numbers of the places that repeat the same logic at v5 and v7 |
| `REV-999-DEDUP-DUPLICATION.md` | Copy of the rewrite lane's list of nine duplicated items at the current head (written by lane REV-999-DEDUP at 11:59 UTC; reused, not re-derived) |
| `pr999_body_history.json` | Each edit of the description: characters, visible words, folds, headings, table rows |
| `shape_check_pr999.txt` | The gate's output on #999 as an open PR, as a branch about to be pushed, with both escape flags, and its error path |

## Provenance and rules

| File | Content |
|---|---|
| `provenance.json` | Every session in the chain (title, parent, models per message count, compaction and model-switch times), the head chain, the context size when each version was written, the minute-by-minute timelines of 4 and 11 Dec, and the model and error facts for each code window |
| `rules_in_force.json` | Which instruction files were in the system prompt on 4, 10 and 11 Dec (hash and size), when each later rule first reached the session, skill sizes, and when the lane rule files were first committed |
| `review_briefs_vocabulary.json` | The eight reviewer briefs: model, length, break words, shape words, whether they say "minimal", whether they mention test size or fixtures, and how each review ended (completed with its verdict, or provider error) |

Transcript text stays in the databases. To read a session, open the database read-only (`file:<path>?mode=ro&immutable=1`) and select from `session_message` and `session_part` by the session ID in `provenance.json`. The 1-8 Dec database is the extracted backup under `ledger/old-resume/` on the workstation; the 9-12 Dec one is the live OpenCode database there.

## Scope measurement

| File | Content |
|---|---|
| `prs_candidates.json`, `prs_candidates_measured.json` | Our 15 largest open QubesOS PRs and 45 merged maintainer PRs from the same repositories (three per PR, nearest in added lines) |
| `prs_selected.json` | The final 30: for each of ours, the candidate nearest in added code lines |
| `prs_measured.json` | Detector results for the 30 at K=1, 2, 3, 4 and 6, with head SHAs, so the inputs can be fetched again |
| `prs_15v15.csv`, `prs_summary.json` | One row per PR, and the totals quoted in REPORT.md section 4 |
| `shape_check_30prs.json` | The gate's result on the same 30 |
| `review_to_push_delays.json` | For all 141 of our QubesOS PRs: each review or comment by another person that was followed by a force-push, and the delay |
| `maintainer_comments_on_our_prs.json`, `maintainer_comment_categories.json` | The 54 comments other people left on 30 of our PRs (public text), and the counts by what they object to, with the patterns used |

## Reading the numbers

- "Code line" means an added line that carries code: blank lines, comments, imports and one-token lines are dropped. "Test" means a path under `tests/`, `test/`, `fuzz/` or a `test_*` file.
- "Copied" means inside a block of K consecutive code lines that occurs at least twice in the changed files after the change, with string and number literals normalised. It finds copies, not the same logic written another way.
- Maintainers are authors with the MEMBER or OWNER association in the repository, plus ben-grande, omeg and piotrbartman; bots, hippalectryon-0 and our own account are excluded.
- The size-matched maintainer PRs are those authors' largest changes, mostly features. The typical merged maintainer PR in these repositories adds 4 to 24 lines.
