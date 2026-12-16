# Push instructions: QubesOS/qubes-windows-utils#11, revision of 16 Dec 2026

Kind `[bug:low]` (unchanged): a standard local user in a Windows qube can choose the qrexec handler account; it stays inside the qube. This PR adds only the library API; the behaviour change is in QubesOS/qubes-core-agent-windows#19. Rework of an already submitted PR, so no pacing (user, 16 Dec).

## What is pushed

One commit that replaces the PR's only commit `69793a08ec158e7c373b49ba8b100b642ecc6b97` (tool co-author trailer, message written in a Gemini session).

| | |
|---|---|
| Bundle | `PR-11/qubes-windows-utils-11.bundle`, ref `refs/heads/fix/pipe-server-client-token`; needs `4bc6bebc` |
| Commit (unsigned) | `03109e5b9f5158f7fb8d2888ff876d3179925bab` |
| Tree, as reviewed in the shape round (round 3, ship) | `be4cfa3e9de9c152a488d4cac3e42769c505ed0a` |
| Parent | `4bc6bebc827efdca5b97f9136152ad97ba0bd731` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 2 files, 45 insertions (the PR head has 46: one header comment line cut) |
| Difference from the tested tree `c57ef1d9` | two comments only (`include/pipe-server.h` declaration comment, `PIPE_CLIENT.Token` field comment) |
| Commit message | `PR-11/commit-msg.txt` (no trailer) |
| Title | unchanged: `pipe-server: let the server identify its clients [bug:low]` |
| Body | `PR-11/body.md` (write the proof permalink where it says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd3b22eaf02df7f61e6c67b9f395a6b2eeb61422/proofs/QubesOS__qubes-windows-utils__11-rev/README.md) |

## Steps

1. Re-read the PR. Expected: open, head `69793a08`, no review or comment (true in the snapshot of 16 Dec 01:58 UTC). If somebody wrote since, stop and return the item to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/pipe-server-client-token`, check out `FETCH_HEAD`, compare `git rev-parse 'HEAD^{tree}'` with the tree above and the author and committer with the identity above.
3. Sign (`git commit --amend --no-edit -S`); the tree must stay `be4cfa3e...` and the message must equal `PR-11/commit-msg.txt`.
4. `git push --force-with-lease=fix/pipe-server-client-token:69793a08ec158e7c373b49ba8b100b642ecc6b97 <fork> HEAD:fix/pipe-server-client-token`.
5. Publish `proof-for-publish/QubesOS__qubes-windows-utils__11-rev/` from this lane's dir as `proofs/QubesOS__qubes-windows-utils__11-rev/` (beside the existing `proofs/QubesOS__qubes-windows-utils__11/`, which it links). Put the permalink of its README.md where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd3b22eaf02df7f61e6c67b9f395a6b2eeb61422/proofs/QubesOS__qubes-windows-utils__11-rev/README.md.
6. Replace the PR body with `body.md`. Title unchanged.
7. No reply: nobody has commented on the PR.
8. After the push, check `policy/qubesos/code-signing` and the GitLab build on the new head.
9. QubesOS/qubes-core-agent-windows#19 names this PR as its dependency with head `69793a08`; its push steps check that this PR is "still open at 69793a08 or merged". Push this revision together with or before #19's, and tell that lane's judge the new head `<signed sha>` (the code is the same apart from two comments).

## Records

- Decision, plan, answers: `PR-11/DECISION.md`, `PR-11/PLAN.md`, `PR-11/round-1-RESPONSES.md`, `PR-11/round-2-RESPONSES.md`.
- Council: `COUNCIL/RESUBMIT-V3-windows-utils-PR-11/` (round 1 plan, round 2 shape shrink, round 3 shape ship with `TREE.txt`) and `COUNCIL/RESUBMIT-V3-windows-utils-PR-11-body/` (prose).
