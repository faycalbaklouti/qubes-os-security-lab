# Push: codewhitesec/qubes-keepass#14

- Branch: `xfce-focused-window` on faycalbaklouti/qubes-keepass, base `main` (cd22a3850988360c788c8aa3b24f31e185db86a9).
- PR head seen before this revision: d87d050357629761b77222aaae93372883ad894d (read 2026-12-16 from the GitHub snapshot taken 05:11Z; no reviews, no comments).
- New head: 6e48f024ac7d517743365a8c436bc7a1b28adda5, tree b6f631db44fa219bae7886f1387b2f9e5ae2d1f7 (shape round 3: ship). The tree is unchanged from d87d050; only the commit was written again and its message changed.
- Bundle: `xfce-focused-window.bundle` (prerequisite cd22a38, one commit). Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers.
- Steps: `git fetch <bundle> xfce-focused-window`, sign the commit (`git commit --amend -S --no-edit`, keep the tree), check `git rev-parse HEAD^{tree}` = b6f631db44fa219bae7886f1387b2f9e5ae2d1f7, `git push --force-with-lease=xfce-focused-window:d87d050357629761b77222aaae93372883ad894d`, then replace the PR body with `body.md`. The title is unchanged.
- No reply: nobody asked for this change.
