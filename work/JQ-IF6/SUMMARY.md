# JQ-IF6: judge of the IF6 queue items

Judge worker JQ-IF6 (Opus 5.5), 2026-12-13 01:03-01:30 UTC. Wrote none of the judged texts.

| Item | Decision | Result |
|---|---|---|
| IF6-desktop-linux-manager-10117-pr | posted | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/368, `qui-updater: refresh details pane on selection changes [bug:low]`, head 2818fba1928b2828a81af8d51883146758c58422 (signed C639016166787AC6, code-signing success) |
| IF6-core-admin-linux-10392-pr | held, re-queued | spacing only: our core-admin-linux #255 is <24 h old and marmarek's #254 review is answered first; `items/IF6-core-admin-linux-10392-pr-spaced.json`, not_before 2026-12-13T18:18:00Z, judged title `[bug:mid]` |

Records: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/done/IF6-desktop-linux-manager-10117-pr.md`, `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/held/IF6-core-admin-linux-10392-pr.md`.
Judged texts: `planned/`. Clarity notes: `judgements/`. CI-equivalent run for both commits: `verify-ci-aws3.log` (aws3 boot_id b09c74d7, Fedora 41 container): the new tests fail on unpatched main in both repos and pass with the fixes; full suites 448 passed / 1 skipped (desktop-linux-manager) and 47 passed (core-admin-linux); black, pylint 10.00/10 (same on main) and mypy clean.

Spacing for other judges: the next new PR of ours in QubesOS/qubes-desktop-linux-manager should not go out before 2026-12-14 01:24 UTC (JQ-IF4's #10896 item was claimed but not posted at that time). core-admin-linux: #10392 is scheduled for 2026-12-13 18:18 UTC, after R1's #254 revision.

Matrix: `matrix-inbox.jsonl` checked right before posting (01:24 UTC): no message from an `:invisiblethingslab.com` sender after 2026-12-13 00:25 UTC; the user's question to marmarek is still unanswered.

Side effect: the fork `faycalbaklouti/qubes-desktop-linux-manager` had its `main` fast-forwarded to upstream (merge-upstream API) before the branch push. Temporary clones (local /tmp/opencode/JQ-IF6, aws `src/`, aws3 `~/jq-if6`) were removed.
