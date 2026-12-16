# Push instructions: QubesOS/qubes-core-agent-windows#19, revision of 16 Dec 2026

Kind `[bug:low]`: a local user of a Windows qube can have a qrexec handler run as SYSTEM or as another user; it stays inside the qube, so it is not a Qubes security issue. Non-security: the pipeline pushes it only when the repository has no other open non-security PR of ours waiting for a maintainer (one open per repository).

## What is pushed

One commit that replaces the PR's only commit `4a00bf6d4b47e8a28547be688969aabf5f7bab5d` (subject over 60 characters, tool co-author trailer, one unrelated hunk).

| | |
|---|---|
| Bundle | `PR-19/qubes-core-agent-windows-19.bundle`, ref `refs/heads/fix/qrexec-agent-client-user`; needs `02d51a15` |
| Commit (unsigned) | `b4d9208040ba9fbc02e978666caac283c7cfa3fd` |
| Tree, as reviewed in the shape round | `eb976ca2f63870e5d041e9fe1922156480146024` |
| Parent | `02d51a15f681ffc9207e2c02d823126c672c105d` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 131 insertions, 28 deletions (the PR head has 134 and 27) |
| Commit message | `PR-19/commit-msg.txt` (no trailer) |
| Title | `PR-19/pr-title.txt`: `qrexec-agent: restrict handler account selection to SYSTEM [bug:low]` |
| Body | `PR-19/body.md` (write the proof permalink where it says PROOF_URL) |
| Dependency | QubesOS/qubes-windows-utils#11 (ours, open, head `69793a08` tested); the body says `Requires:` it |

## Steps

1. Re-read the PR. Expected: open, head `4a00bf6d`, no review or comment (true in the snapshot of 15 Dec 23:51 UTC). If somebody wrote since, stop and return the item to this lane. Check that QubesOS/qubes-windows-utils#11 is still open at `69793a08` or merged; if it changed, return the item.
2. In a clone of the fork: `git fetch <bundle> fix/qrexec-agent-client-user`, check out `FETCH_HEAD`, compare `git rev-parse 'HEAD^{tree}'` with the tree above and the author and committer with the identity above.
3. Sign (`git commit --amend --no-edit -S`); the tree must stay `eb976ca2...`, and the message must equal `PR-19/commit-msg.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/qrexec-agent-client-user:4a00bf6d4b47e8a28547be688969aabf5f7bab5d <fork> HEAD:fix/qrexec-agent-client-user` (one commit replaces one commit).
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/` from this lane's dir as `proofs/QubesOS__qubes-core-agent-windows__19-rev/` (beside the existing `proofs/QubesOS__qubes-core-agent-windows__19/`). Put the permalink of its README.md where `body.md` says PROOF_URL.
6. Replace the PR body with `body.md` and the title with `pr-title.txt` (one edit each).
7. No reply: nobody has commented on the PR.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head; the pipeline builds against the windows-utils it fetches, which needs #11 for `QpsGetClientToken()`.

## Records

- Decision, plan and answers: `PR-19/DECISION.md`, `PR-19/PLAN.md`, `PR-19/round-1-RESPONSES.md`; tracker note for the dropped hunk: `PR-19/TRACKER-NOTE-request-fields.md`.
- Council: `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19/` (round 1 plan, round 2 patch, round 3 shape) and `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19-body/` (prose).
- Build and live run: the proof folder.
