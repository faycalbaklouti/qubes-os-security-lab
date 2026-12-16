# PR 257 push instructions for the judge

Target: QubesOS/qubes-core-qrexec#257, head branch `fix/vchan-buffer-fallback` on faycalbaklouti's fork, base `main`. The commits sit on 662cbf08f7433633470d34b5cd05676b035c609f, as the PR does now (one CI-only commit behind `main`; the PR is mergeable).
PR head seen: 3f4e0451f6a05d207c8521e2e2ef2f38ed485b8c (no review, no comment by a person; label Low priority; GitHub snapshot of 16 Dec 03:03 UTC).

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-257/PR-257.bundle fix/vchan-buffer-fallback`: two commits on top of 662cbf08.
2. Check `git rev-parse FETCH_HEAD^{tree}` = babe5c6d45d63e1a950276f4ec50e68e9b0b4131 (shape round 3 of COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-257 said ship for this tree).
3. Sign both commits (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers), keeping the trees.
4. Force-push once to `fix/vchan-buffer-fallback` (replaces 3f4e0451, which had a Co-authored-by trailer and the tests in the fix commit).
5. Set the title from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-257/title.txt` (the new commit subject plus the tag) and the body from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-257/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-qrexec__257-v3/README.md replaced by the permalink of proofs/QubesOS__qubes-core-qrexec__257-v3/README.md.

No reply: nobody asked for the change.
