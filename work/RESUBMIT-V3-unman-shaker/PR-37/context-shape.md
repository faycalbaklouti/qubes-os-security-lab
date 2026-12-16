# Context for the shape review of unman/shaker#37

- Repository checkout at the PR head (detached, commit 8958e893, tree a01e116d): /srv/lanes/RESUBMIT-V3-unman-shaker/work/wt-37
  The base is origin/main 963a992 in the same repository (`git -C /srv/lanes/RESUBMIT-V3-unman-shaker/work/wt-37 diff origin/main HEAD`).
  Open any file there: qubes-doc/ and qubes-builder/ (install.sls, clone.sls, gh.asc, gh-cli.repo), qubes-doc.spec, qubes-builder.spec.
- The PR has one commit, final.patch; most of it is GitHub's key data. The decision (keep the commit, write only the PR body again) and its reasons are in DECISION.md.
- The repository has no test framework and no CI.
- Both new files equal what GitHub publishes (checked 2026-12-16T01:36Z): https://cli.github.com/packages/githubcli-archive-keyring.asc sha256 cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd, https://cli.github.com/packages/rpm/gh-cli.repo sha256 29481151c94b18968d47dc5987c7ccc9c663a94fb819cc1cc9385b5d2f5d3a93.
- Evidence of this tree: 12 Dec live run on bare-metal Qubes OS 4.3.2 with Fedora 44 qubes (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0b44445409c57751f380ec0a5dd11177873c169b/proofs/unman__shaker__gh-signing-key/README.md) and the 15 Dec container runs on Fedora 42, 43 and 44 (container-matrix log in /srv/lanes/RESUBMIT-V3-unman-shaker/work/prev/RESUBMIT-CODE-unman-shaker-w2/PR-37/logs/container-matrix-20261215.log, variants main, pr, asc-only, reverted, main-noimport, pr-noimport).
- This round is the removal-only shape review of the tree that ships: a01e116d5559090dd364cc82c81855f51ef7b334.
