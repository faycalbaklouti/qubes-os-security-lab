# Responses, RESUBMIT-V3-core-admin-4-PR-1024 round 2 (shape)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Verdict: ship, no blocking point. Tree judged: 250e367ed3c8a4e22a6cd2415d6bbb89cc84184e. Diff before and after this round: 2 files changed, 96 insertions(+), 7 deletions(-) (unchanged).

## NON-BLOCKING

1. Smallest fix: agreed.
2. Ownership: agreed; the single target wait stays in the finally block.
3. Helpers: _cancel_on_error() reused, TC_20_BackupTarget kept.
4. Tests: none deleted.
5. The 10-second limit in run_backup() applies to the existing callers too: kept, so that a regression fails instead of hanging the suite.

After this round only the subject of the last commit changed (63 characters, a style-check FAIL for this repository's limit, to 50). The tree is the same; round 3 judges the exact series.
