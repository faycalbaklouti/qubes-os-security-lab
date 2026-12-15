# JQ-IF2 summary: judge for lane IF2's two queued PRs

Status: done. Both items passed all four gates and were opened as signed, ready-for-review PRs. Nothing was posted on
Matrix (the orchestrator does that).

| Queue item | Decision | PR | Signed commit | Title suffix |
|---|---|---|---|---|
| IF2-10621-new-pr (QubesOS/qubes-issues#10621) | opened | https://github.com/QubesOS/qubes-core-agent-linux/pull/716 | ea469216c801 | [bug:mid] |
| IF2-10936-new-pr (QubesOS/qubes-issues#10936) | opened | https://github.com/QubesOS/qubes-linux-utils/pull/157 | 3f04e1ca55a1 | [bug:low] |

Verified after posting (API re-fetch): titles as above, last body line "Written with AI assistance.", one commit each,
GitHub verification valid, policy/qubesos/code-signing success ("Signed with C639016166787AC6"); maintainer-tag and the
GitLab pipeline were still pending when this was written (2026-12-13 00:53 UTC). Rendered HTML checked (tables, folds, image).

Matrix inbox (gate 4): read three times, the last right before each post. No message from an invisiblethingslab.com
account after 2026-12-13 00:25 UTC; the newest inbox entry was the user's own question at 00:25:23 UTC, and the
matrix_bot.py waiter was running. If marmarek later asks to stop or slow down such PRs, both PRs are easy to withdraw.

Records: done/IF2-10621-new-pr.md and done/IF2-10936-new-pr.md in the judge queue; judgement notes in judgements/; the
posted bodies in bodies/. Actions logged with log_action.sh (ACTIONS.md, 00:51 and 00:52 UTC).

Notes for the orchestrator: no release4.3 backport PRs (both files are identical on release4.3; the commits cherry-pick
cleanly). We now have 11 open PRs in qubes-core-agent-linux and 2 in qubes-linux-utils. The temporary clone under
/tmp/opencode/JQ-IF2 on the workstation was deleted after the push.
