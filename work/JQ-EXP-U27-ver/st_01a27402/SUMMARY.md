# JQ-EXP-U27-ver: judge for two EXP-U27-ver queue items (senpi child st_01a27402)

Both items are held pending the user's decision on submissions. The orchestrator's hold, received about 10:15 UTC on 14
Dec, overrode the brief before anything public happened. This judge posted, pushed, signed, edited and published nothing
(GitHub, tracker, Matrix) and started no subagents.

| Item | Decision | Visible words | Records |
|---|---|---|---|
| EXP-U27-11352-link (comment on QubesOS/qubes-issues#11352) | held; judged ready to post unchanged | 96, no fold | `JUDGE-QUEUE/held/EXP-U27-11352-link.md`, `st_01a27402/final/11352-comment.md` |
| EXP-U27-expire-after-suspend-pr (new PR on QubesOS/qubes-core-admin) | held; judged ready; `[sec:low]` confirmed; no duplicate; commit review passed | 250, plus 4 folds (27,305 characters) | `JUDGE-QUEUE/held/EXP-U27-expire-after-suspend-pr.md`, `st_01a27402/final/pr-title.txt` and `pr-body.md`, `st_01a27402/review-commit.md` |

Word counts: text above the first fold, link URLs and table rules removed, tokens with a letter or digit, disclosure line included.

## What was checked (read-only)

- #11352 live at 10:1x UTC:
  - 9 comments, unchanged since emanruse at 07:30 UTC, with no maintainer comment.
  - The promised follow-up for ryrona2 is not posted yet.
- Duplicate gate for the PR:
  - Open and closed PRs in QubesOS/qubes-core-admin and issues in QubesOS/qubes-issues (8 searches).
  - Our 22 open core-admin PRs.
  - The tracker's `docs/submissions.md`.
  - None covers the suspend case. #999 (ours, same timer, qubesd restart) is independent; the new test fails on its head.
- Freshness:
  - `main` is still e4f81ba1, the commit's parent.
  - #999 is open, CHANGES_REQUESTED, head cbb0d313.
  - The patch applies cleanly (`git apply --check` on the two files) to `main`, v4.3.53 and `release4.3`. That replaced
    the planned text's unproven "cherry-picks cleanly onto release4.3".
- Code facts the texts rely on, read on `main`:
  - `Firewall.save()` skips expired rules, fires `firewall-changed` and re-arms the timer.
  - `qdb_entries()` skips expired rules.
  - The hook's `isinstance` lines and `broad-except` match the neighbouring suspend code.
  - In qubes-core-agent-linux, `qubes-firewall.service` is only `Before=qubes-network.service`, with no `Requires=`.
  - The Qubes docs say the firewall "can fully protect against leaks of type 3".
- Both pinned proof READMEs (a66993cb, c890846c) exist.
- The final PR body was scanned for host names, IPs, lab qube names, internal IDs and model names: none left.

## Still open for the orchestrator

- The user's decision on submissions. If it is "continue", follow the steps at the end of each held record.
- The second-family (Gemini) review of the PR's kind and priority was not done (the brief forbade subagents). The
  verifier (Fable family) and this judge (Opus) agree on `[sec:low]`.
- Two judge sessions ran on this lane:
  - I claimed both items at 10:08 UTC.
  - My claim dirs were removed by someone else before 10:20 UTC.
  - A second judge session started in this dir at 10:20:40 UTC (`started.txt`) and re-claimed both items.
  - I did not touch its claims or files. My held records went in with no-clobber copies, and `NOTE-from-st_01a27402.md`
    tells it the items are judged.
- Local scratch:
  - My scratch dir `/tmp/opencode/JQ-EXP-U27-ver/work` on the workstation was removed by someone else at about 10:15 UTC.
  - Someone else created an `in/` staging dir in its place, which isn't mine and was left alone.
  - No clone was ever made. My own scratch (`/tmp/opencode/jq-u27v-st01a27402`) is deleted at the end.

## Files in st_01a27402/

- `final/11352-comment.md`, `final/pr-title.txt`, `final/pr-body.md`: the texts to post unchanged (sha256 in the held records).
- `review-commit.md`: the line-by-line maintainer-view review of commit d66a54e6.
- `held-*.md`: copies of the two held records. `SUMMARY.md`: this file.
