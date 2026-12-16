# Context for the shape review of unman/shaker#36

- Repository checkout at the PR head (detached, commit 45a08709, tree bf2de574): /srv/lanes/RESUBMIT-V3-unman-shaker/work/wt-36
  The base is origin/main 963a992 in the same repository (`git -C /srv/lanes/RESUBMIT-V3-unman-shaker/work/wt-36 diff origin/main HEAD`).
  Open any file there: git/qubes.Git (the service), git/git-qrexec and git/add-remote (the client), git/README.md (the policy rules), git/create.sls and git/install.sls, git.spec.
- The PR has one commit, final.patch. The decision (keep the commit, write only the PR body again) and its reasons are in DECISION.md.
- The repository has no test framework and no CI. Checks run: sh -n, dash -n and shellcheck -s sh on main and on the head (same two notes on both, nothing for the new line).
- End-to-end proof of this exact tree (installed qubes.Git SHA-256 b9dc3002..., the hash of git/qubes.Git at 45a08709): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c0f8d995d825c813c6a1a86c368a4f70b79b410d/proofs/unman__shaker__git-repo-argument-debian/README.md
- This round is the removal-only shape review of the tree that ships: bf2de5749eca4d585f9f6fac39f383ead6e1a239.
