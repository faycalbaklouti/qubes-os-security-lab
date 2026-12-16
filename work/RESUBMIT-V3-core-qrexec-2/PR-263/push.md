# PR 263 push instructions for the judge

Target: QubesOS/qubes-core-qrexec#263, head branch `fix/remotevm-transport-target` on faycalbaklouti's fork, base `main` (af105736920a03d5ad1baa4c0406c67578404d20).
PR head seen: ff1fdbdfaf54db9a6678c319241a3709b1ee7045 (no review, no comment by a person; GitHub snapshot of 16 Dec 03:03 UTC).

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-263/PR-263.bundle fix/remotevm-transport-target`: two commits on top of af105736.
2. Check `git rev-parse FETCH_HEAD^{tree}` = ce404c673990757b8aa7b1de00735face6451a8a (shape round 2 of COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-263 said ship for this tree; it is also the tree now on the PR).
3. Sign both commits (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers), keeping the trees.
4. Force-push once to `fix/remotevm-transport-target` (replaces ff1fdbdf, which had the tests in the fix commit).
5. Set the body from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-263/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-qrexec__263-v3/README.md replaced by the permalink of proofs/QubesOS__qubes-core-qrexec__263-v3/README.md. Title unchanged.

No reply: nobody asked for the change.
