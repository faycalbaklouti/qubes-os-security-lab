# Lane JQ-IF3: judge for IF3's two Qube Manager PRs (2026-12-13, 00:41-00:58 UTC)

Status: done. Both items passed every gate and were opened as ready-for-review PRs on QubesOS/qubes-manager, signed with C639016166787AC6. Nothing was posted on Matrix, and no subagents were started.

| Item | Decision | PR | Signed commit | Title |
|---|---|---|---|---|
| IF3-qubes-manager-10996-pr | opened | https://github.com/QubesOS/qubes-manager/pull/485 | `1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c` (tree `8c730e3f`) | Fix crash when a thread finishes during a message box [bug:mid] |
| IF3-qubes-manager-10433-pr | opened | https://github.com/QubesOS/qubes-manager/pull/486 | `5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2` (tree `41c8d2aa`) | Accept dots in the clone name and search fields [bug:low] |

Records: `JUDGE-QUEUE/done/IF3-qubes-manager-10996-pr.md` and `JUDGE-QUEUE/done/IF3-qubes-manager-10433-pr.md` (gates, priority reasoning, body changes). Final bodies: `bodies/qubes-manager-485-body.md`, `bodies/qubes-manager-486-body.md`.

## Gate results

- Issues: both open, user-reported, unassigned, no PR, nobody working on them (Jayant-kernel's offer on #10996 from 2026-09-22 got no go-ahead and no PR; he is credited by name in #485). Re-checked at 00:54 UTC.
- Maintainer view: both fixes are the smallest idiomatic change; every copy that matters is covered (`clear_threads` in both files; the two enabled name validators, the disabled one explained). `git merge-tree`: clean against #483, #474, #458, #473 and each other; both cherry-pick cleanly onto `release4.3`, so no backport PRs.
- Pacing: #484's review was answered on 2026-12-10 and awaits marmarta; her standing condition (real Qubes OS test, screenshots for GUI PRs) is met; no request to pace or stop.
- Proof: real Qubes OS 4.3.2 (KVM VM, KSM on at L0 per the proof READMEs), stock vs patched RPMs, full-screen screenshots viewed, traces matched against the published logs, unit tests fail-before and pass-after.
- Matrix: inbox checked at 00:54:20, 00:55:06 and 00:55:08 UTC; no `:invisiblethingslab.com` message after 2026-12-13 00:25 UTC.

## Verification after posting

- API re-fetch of #485 and #486: titles as above, last body line `Written with AI assistance.`, one commit each, verified ("valid"), `policy/qubesos/code-signing` success, closing references to qubes-issues#10996 and #10433.
- Public pages fetched without login: 200, table, 4 folds, AI line; screenshot URLs serve PNGs anonymously.
- ACTIONS.md: push and both PRs logged.

## Cleanup

The temporary clone `/tmp/opencode/JQ-IF3` (7.2 MB with the merge-tree history) was deleted after the push; the local notes directory is removed at the end of the lane.

## Model

All steps ran on claude-opus-5-5 (Anthropic); no refusals.
