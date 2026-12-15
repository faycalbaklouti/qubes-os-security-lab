
## Matrix steer check (added after posting)

This gate arrived after the PR was opened at 00:35 UTC: don't post if an invisiblethingslab.com account asked, after 2026-12-13 00:25 UTC, to stop, pause or slow down PRs for existing user reports. I checked /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl at 00:39 UTC. It has 10 records. The only messages from ITL accounts are @ben:invisiblethingslab.com's from 2026-12-12 at 15:29 and 17:58 UTC, and none from an ITL sender is newer than 00:25 UTC. The newest record (00:25:23 UTC) comes from another sender and was ignored, as instructed.

The logger was running. matrix_bot.py wait and the watch loop were alive, and matrix-state.json and matrix-wait-state.json were updated at 00:39 UTC. Both paths append every room message, ITL ones included, to the inbox. So the stop condition didn't hold at posting time or at the check, and the PR stands. If marmarek later asks to slow down, the orchestrator decides what happens to the open PRs.
