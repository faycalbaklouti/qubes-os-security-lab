# Push instructions: QubesOS/qubes-core-agent-windows#19, revision of 16 Dec 2026

Kind `[bug:low]`: a local user of a Windows qube can have the local program of an allowed qrexec call run as SYSTEM or as another user; it stays inside the qube, so it is not a Qubes security issue. This is rework of a PR we already submitted, so it is not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that").

## What is pushed

One commit that replaces the PR's only commit `4a00bf6d4b47e8a28547be688969aabf5f7bab5d` (subject over 60 characters, tool co-author trailer, one unrelated hunk, parts written by a Gemini model).

| | |
|---|---|
| Bundle | `PR-19/qubes-core-agent-windows-19.bundle`, ref `refs/heads/fix/qrexec-agent-client-user`, sha256 `f8157553781c28c0c0cfffd296a39f6d6d43afe4a9ca5661e02639d45e73ae5f`; needs `02d51a15` |
| Commit (unsigned) | `1ee326f75b4f6430b341985f4651fd5f5c9cffa9` |
| Tree, as reviewed in the shape round | `3c528710029fb7912cd6d3142942172a5c5ce1ee` |
| Parent | `02d51a15f681ffc9207e2c02d823126c672c105d` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 105 insertions, 30 deletions (the PR head has 134 and 27) |
| Commit message | `PR-19/commit-msg.txt` (no trailer) |
| Title | `PR-19/pr-title.txt`: `qrexec-agent: restrict handler account selection to SYSTEM [bug:low]` (the new commit subject plus the tag) |
| Body | `PR-19/body.md` (write the proof permalink where it says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/601fa7fe1f790917b11bb16e7d90ab8d444535a9/proofs/QubesOS__qubes-core-agent-windows__19-rev/README.md) |
| Dependency | QubesOS/qubes-windows-utils#11 (ours, open, head `69793a08` tested; its own rework item changes only two comments); the body says `Requires:` it |

## Steps

1. Re-read the PR. Expected: open, head `4a00bf6d`, no review or comment (true in the snapshot of 16 Dec 01:58 UTC). If somebody wrote since, stop and return the item to this lane. Check that QubesOS/qubes-windows-utils#11 is still open (at `69793a08` or its comment-only rework) or merged; if its code changed, return the item.
2. In a clone of the fork: `git fetch <bundle> fix/qrexec-agent-client-user`, check out `FETCH_HEAD`, compare `git rev-parse 'HEAD^{tree}'` with the tree above and the author and committer with the identity above.
3. Sign (`git commit --amend --no-edit -S`); the tree must stay `3c528710...`, and the message must equal `PR-19/commit-msg.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/qrexec-agent-client-user:4a00bf6d4b47e8a28547be688969aabf5f7bab5d <fork> HEAD:fix/qrexec-agent-client-user` (one commit replaces one commit).
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/` from this lane's dir as `proofs/QubesOS__qubes-core-agent-windows__19-rev/` (beside the existing `proofs/QubesOS__qubes-core-agent-windows__19/`, which its README links). Put the permalink of its README.md where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/601fa7fe1f790917b11bb16e7d90ab8d444535a9/proofs/QubesOS__qubes-core-agent-windows__19-rev/README.md.
6. Replace the PR body with `body.md` and the title with `pr-title.txt` (one edit each).
7. No reply: nobody has commented on the PR.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head; the pipeline builds against the windows-utils it fetches, which needs #11 for `QpsGetClientToken()`, so a build failure there before #11 is merged is expected.

## Records

- Decision and plan: `PR-19/DECISION.md`, `PR-19/PLAN.md`; answers: `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19/round-{1,2,3}/RESPONSES.md`; tracker note for the dropped hunk: `PR-19/TRACKER-NOTE-request-fields.md`.
- Council: `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19/` (round 1 plan, round 2 patch, round 3 shape on this tree: GPT 6.3 Astra, `ship`, RESULT clean, `TREE`) and `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19-body/` (prose).
- Checks: `style-check --kind commit-msg` 0 failures, 0 warnings; `--kind shape` 0 failures, 1 size warning (reason in DECISION.md); proof README `--kind issue` 0 failures, 1 warning (the one-line model list).
- Build and live run: the proof folder (EWDK Release and Debug, 0 warnings; five arms with nine cases each).
