# PR 259 push instructions for the judge

Target: QubesOS/qubes-core-qrexec#259, head branch `agent-no-idle-wakeup` on faycalbaklouti's fork, base `main` (af105736920a03d5ad1baa4c0406c67578404d20, the current `main`).
PR head seen: 5bd4768654d828f09ce9b7fde9ecd246dce5ac76 (no review, no comment by a person; GitHub snapshot of 16 Dec 05:11 UTC).

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-259/PR-259.bundle agent-no-idle-wakeup`: two commits on top of af105736.
2. Check `git rev-parse FETCH_HEAD^{tree}` = d1bfa463b9bd73502b58fed8db80ed5c38e274de (shape round 3 of COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-259 said ship for this tree) and `FETCH_HEAD~1^{tree}` = 9cf99e1d96036a47610cc50d81b6cb7c4db6ae5e (the fix commit alone, which passes the suite).
3. Sign both commits (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers), keeping the trees.
4. Force-push once to `agent-no-idle-wakeup` (replaces 5bd47686, which had a Co-authored-by trailer and the tests in the fix commit).
5. Keep the title. Set the body from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-259/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-qrexec__259-v3/README.md replaced by the permalink of proofs/QubesOS__qubes-core-qrexec__259-v3/README.md.

No reply: nobody asked for the change.
