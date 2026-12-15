# Lane JQ-IF1: judge for IF1-10926-pr and IF1-9890-pr

Status: done. Both items passed every gate and are open as ready-for-review PRs on QubesOS/qubes-core-admin-client. Nothing was posted on Matrix, and no subagents were used; this session ran on anthropic/claude-opus-5-5, so it wrote the prose itself.

| Item | Decision | PR | Signed commit | Title |
|---|---|---|---|---|
| IF1-10926-pr | opened | https://github.com/QubesOS/qubes-core-admin-client/pull/547 | c12b4e7f907e | vm: fix klass of dom0 without a cached class [bug:low] |
| IF1-9890-pr | opened | https://github.com/QubesOS/qubes-core-admin-client/pull/548 | 55c137579d3a | qvm-device: list only the selected qubes' assignments [bug:low] |

Records: ../JUDGE-QUEUE/done/IF1-10926-pr.md and ../JUDGE-QUEUE/done/IF1-9890-pr.md (gates, priority call, body changes, backport, CI). Clarity judgements are in judgements/. The exact posted titles and bodies, with their diffs against IF1's plan, are in posted/.

I verified both PRs after posting by re-fetching them through the API:

- Titles are as above, and the last body line is "Written with AI assistance."
- Head SHAs equal the signed commits, GitHub's signature verification says "valid", and `policy/qubesos/code-signing` passes.
- GitHub links #547 to qubes-issues#10926 and #548 to qubes-issues#9890.
- The rendered body_html has 3 details folds and 1 table, and every code block is closed.

GitLab CI was pending. I expect it to go red only on the pre-existing pylint 4.2 and fc41 reproducibility jobs, as on our other PRs on base 9bd168a; the done records have the details.

The local clone /tmp/opencode/JQ-IF1 (3.2 MB) was removed after the push.

There are no follow-ups for the orchestrator. If a maintainer asks for release4.3 PRs, the unsigned backport branches are in ../IF1/r43-backport.bundle.

## Matrix steer check (added after posting)

This gate arrived after the PR was opened at 00:35 UTC: don't post if an invisiblethingslab.com account asked, after 2026-12-13 00:25 UTC, to stop, pause or slow down PRs for existing user reports. I checked /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl at 00:39 UTC. It has 10 records. The only messages from ITL accounts are @ben:invisiblethingslab.com's from 2026-12-12 at 15:29 and 17:58 UTC, and none from an ITL sender is newer than 00:25 UTC. The newest record (00:25:23 UTC) comes from another sender and was ignored, as instructed.

The logger was running. matrix_bot.py wait and the watch loop were alive, and matrix-state.json and matrix-wait-state.json were updated at 00:39 UTC. Both paths append every room message, ITL ones included, to the inbox. So the stop condition didn't hold at posting time or at the check, and the PR stands. If marmarek later asks to slow down, the orchestrator decides what happens to the open PRs.
