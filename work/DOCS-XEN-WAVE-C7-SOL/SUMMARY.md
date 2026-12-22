# Xen audit coverage page handoff

This documentation patch adds the December 22, 2026 Xen audit snapshot and one row in the root README’s existing index. It does not change the ranked findings tables or any existing audit report. No commit, push, post, mail or publication was performed in this lane.

| File | Change |
|---|---|
| `docs/audits/xen-per-file-2026-12.md` | Records the exact scope and counts, calibration, source verification, live evidence tiers, routing state and model provenance. |
| `README.md` | Links to the audit page from the existing indexes table. |

## Sources and decisions

- `input/coverage.md` and `input/coverage.json`: checked all six chunk and ledger rows, all 24 function counts, all five verifier categories and the six exact same-family IDs. The 11 data-only chunks are skips, not completed reviews. The report separates the 49 reproductions among `needs-lab` leads from the 51 across all verdicts. Those 51 and 11 source confirmations account for the collector’s 62 finding entries, not 62 distinct vulnerabilities.
- `XEN-WAVE-SETUP-20261219/SUMMARY.md` and `xenwave/README.md`: checked both source and package commits, patch counts, scope and r43 delta rules. No live tests were repeated for the report.
- `XFC-SCORE-20261220/SUMMARY.md`: confirmed 3/3 seeded defects found. The score is not an estimate for unseeded code.
- The B1–B9 triage summaries, B1 fix and B3/B4 review statuses, and `XEN-DEVEL-PLAN-FIX2-SOL/SUMMARY.md`: distinguished accepted routing from sending a report. The B5 and B6 record-only reviews were not technical approvals. The page keeps B5–B9 and the 33 lab retries pending at the cutoff.
- `JUDGE-QUEUE/done/XEN-X0020-mail.md` and `JUDGE-QUEUE/items/XEN-X0075-mail.json`: confirmed the sent/queued distinction. The S2 proof commit is an ancestor of the tracker base. The public page records that the proof exists but does not direct readers to reproduction materials.
- The tracker baseline, `docs/submissions.md`, GitHub snapshot index (`2026-12-22T12:20:28Z`), and queue listing showed no duplicate of the audit page. The submissions index is a general pointer for public issues and PRs, not a receipt for these two mails. Anonymous GitHub web lookup did not return usable repository contents; publication claims came from the queue and tracker commit, not a new public fetch.

## Checks

- Exact base in `BASE.txt`. The requested clone and a shallow clone both failed on missing promisor blobs from the lab checkout. A filtered clone recursively attempted to backfill missing objects, so it was stopped. The final isolated sparse checkout used the original commit, tree objects and exact file blobs read from the tracker. The baseline README matched the pinned Git archive byte for byte. The source checkout was not changed.
- Both Markdown files passed `render_md.py --check` without errors. The README has 12 matching pre-existing table warnings. The new page has no renderer warnings. All new tables fit the 390 px preview, including the expanded folds. Compared the README index at desktop and phone widths and inspected the audit page in light and dark themes.
- `style-check --kind issue` returned zero failures for both files. The audit page keeps the `Models used:` line because the audit page itself is the requested public provenance record, not an issue body. The README has four unchanged identifier-density warnings in its package-version and audit-path text. None came from the new row.
- `style-check --kind shape`, `git diff --check`, `git apply --check --whitespace=error` on the publisher’s read-only checkout at the pinned commit, and the reverse check on the edited copy passed. The README delta is exactly one inserted line. The audit page is new, so there is no before screenshot for it.

The checked patch has SHA-256 `c7461826c8e87af960ced19aa829e80f479d0b4f96e664589e26124a6311d88f`.

At handoff the publisher checkout had advanced to `132e90911fabd609a44b3ea9c040f3ddf1e6625d`, a descendant of the base. Neither destination path nor the submissions index changed. The exact reviewed patch also passed `git apply --check --whitespace=error` there.

## Council

Round 1 ran on Gemini 4 Neon and requested plan changes. The response records which points changed the draft and which were limited by the brief. Rounds 2 and 3 used Gemini 4 Neon for the cut and reader reviews. Round 3 returned `RESULT: clean (0 open reader points)` on the final patch. The reviewer suggested cutting the dated cutoff, calibration zeroes and the planned refresh sentence. All three remain to preserve the requested scope and figures. The exact input patch hash matches the staged patch. The review records and `RESPONSES.md` are in `COUNCIL/DOCS-XEN-WAVE-C7-SOL/round-{1,2,3}`.

The reader asked why the one-go and redo columns do not sum to coverage. The collector's `chunk_counts()` records those as independent flags on the last finished finder result, so both or neither can apply. It also asked what the two reproductions outside `needs-lab` were. Both have `code-note` verdicts, and neither overlaps the 11 source confirmations. The report preserves the original collector categories.

## Model record

| Step | Model |
|---|---|
| Source and publication-state checks | `openai/gpt-6.2-sol` |
| Page and README drafting | `openai/gpt-6.2-sol` |
| Coverage comparisons, style, rendering and patch checks | `openai/gpt-6.2-sol` |
| Plan critique and both prose rounds | `ai-gateway/gemini/gemini-4-neon` |

The setup, calibration, finder, verifier, lab and triage models appear by step on the audit page. Checked relevant local model records against completed assistant turns where available. No independent code review or fresh lab result is claimed.

Skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, qubes-submission-council, git, GitHub and visual-qa on 2026-12-22 UTC. No tracker-specific code-quality repository guide was present. The patch changes Markdown only.
