# PR 280 push instructions for the judge

Target: QubesOS/qubes-gui-agent-linux#280, head branch `dummyqbs-backing-pixmaps-only` on faycalbaklouti's fork, base `main`.
PR head seen: 595931b12e8f82f4a19df717b8c04ebfaa9ab07b (no reviews, no comments).

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-agent-linux/PR-280/PR-280.bundle dummyqbs-backing-pixmaps-only` (one commit on top of 2ff799ab85421dcbb34a2983c8c4e23dd611fc28).
2. Check `git rev-parse FETCH_HEAD^{tree}` = b69eff53fb9752158ed0819590fcd364be78fa32 (shape round 3 said ship for this tree).
3. Sign the commit (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers), keeping the tree.
4. Force-push once to `dummyqbs-backing-pixmaps-only` (replaces 595931b; the old commit carried the test harness and a Co-authored-by trailer).
5. Set the title from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-agent-linux/PR-280/title.txt` and the body from `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-agent-linux/PR-280/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/95394c0be62fb8042bbffd71d4fcf2237affc892/proofs/QubesOS__qubes-gui-agent-linux__280-v3/README.md replaced by the permalink of proofs/QubesOS__qubes-gui-agent-linux__280-v3/README.md.
No reply: nobody asked for the change.
