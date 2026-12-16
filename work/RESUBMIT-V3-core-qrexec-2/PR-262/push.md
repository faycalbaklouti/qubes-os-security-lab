# PR 262 push instructions for the judge

Target: QubesOS/qubes-core-qrexec#262, head branch `fix/register-argument-validate-and-mode` on faycalbaklouti's fork, base `main` (af105736920a03d5ad1baa4c0406c67578404d20, the current `main`).
PR head seen: b63afa9a2d76de296d94ea4f9cca67c1c0a33b1f (no review, no comment by a person; GitHub snapshot of 16 Dec 05:11 UTC).

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-262/PR-262.bundle fix/register-argument-validate-and-mode`: two commits on top of af105736.
2. Check `git rev-parse FETCH_HEAD^{tree}` = bd0f8992652dcc99e6102e854b1d94075b1e5404 (shape round 3 of COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-262 said ship for this tree) and `FETCH_HEAD~1^{tree}` = 519fb70af6ed1232655dc6d162e0cb293090b13f (the fix commit alone, which passes the suite).
3. Sign both commits (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers), keeping the trees.
4. Force-push once to `fix/register-argument-validate-and-mode` (replaces b63afa9a, written by Gemini 4 Carbon, with its second validator, the reformatted script and the mode change). The branch name still says "and-mode"; GitHub can't rename a PR's head branch, so it stays.
5. Set the title from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-262/title.txt` (the new commit subject plus the tag) and the body from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qrexec-2/PR-262/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-qrexec__262-v3/README.md replaced by the permalink of proofs/QubesOS__qubes-core-qrexec__262-v3/README.md.

No reply: nobody asked for the change. The issue QubesOS/qubes-issues#11378 (ours) still asks for mode 0664; this revision leaves the mode alone and its proof page says why. Correcting the issue text is a separate issue-edit, not part of this item.
