# push.md: QubesOS/qubes-desktop-linux-xfce4#39 (pr-revision)

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39 |
| head branch | `fix-ctrl-alt-l-lock` (fork faycalbaklouti/qubes-desktop-linux-xfce4) |
| base | `main`, `ca3b66e8c793c9b0e51f04227128d3a7a83f38fd` |
| PR head seen | `4fdf2b8c6999e8ddc88f1bc2e40b6edc0da7fd2a` (tree `838f32e190b479976d8fcb96384f661a4b6e21e7`) |
| new head | `a5444463d4b4f18dddf129a7c09d4e3eb807e40d`, unsigned, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| tree | `838f32e190b479976d8fcb96384f661a4b6e21e7`: the same tree as the current PR head, the tree of shape round 2 (`COUNCIL/RESUBMIT-V3-desktop-linux-xfce4-PR-39/round-2/TREE.txt`) |
| bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-desktop-linux-xfce4/PR-39/qubes-desktop-linux-xfce4-39.bundle`, one commit on `refs/heads/fix-ctrl-alt-l-lock`, prerequisite `ca3b66e`, sha256 `27d4f6ac726e8273caaa9e62b7d239a10215b447894bd23994aed99c1e020ead` |

Why there's a force-push when the tree is the same: lane IF9 wrote the old commit and left no transcript, so the code was written again in this lane (DECISION.md). The commit message changed slightly. It now says the entry "came from a Fedora patch to libxfce4ui 4.12.1", and one semicolon is split into two sentences. The files are byte-identical, so CI and the end-to-end proof still hold for this tree.

Steps for the judge:
1. Check that nothing moved. `git ls-remote https://github.com/QubesOS/qubes-desktop-linux-xfce4 refs/pull/39/head` should still give 4fdf2b8c..., and `refs/heads/main` should give ca3b66e8.... Also check that nobody has commented or reviewed since the snapshot of 16 Dec 05:11 UTC.
2. Fetch the bundle, sign a5444463 (amend with `-S`, no other change), and check that `git rev-parse HEAD^{tree}` is still 838f32e1.
3. Force-push to `fix-ctrl-alt-l-lock`.
4. Edit the PR body in place with body.md, with PROOF_URL replaced by the proof permalink. Keep the title.
No reply is owed: nobody asked for a change.
