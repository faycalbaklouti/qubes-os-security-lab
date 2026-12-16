# Push plan: QubesOS/qubes-builder-archlinux#83 (pr-revision)

- PR: https://github.com/QubesOS/qubes-builder-archlinux/pull/83, head `faycalbaklouti:fix/pacman-master-key-ramfs`, base `main`.
- Head now: `620536335c04cfd69aab21931c25321031aadbee` (one commit, 5 files, +89/-6, with a `Co-authored-by: sisyphus-dev-ai` trailer).
- Base: `main` at `02f6d3b47785f9bb79a0ccab7f2cb507cc016f39`, which is still the upstream head on 16 Dec 2026.
- New branch: one commit `dcc84e55b52039b2051d9ab43ba6eec41bb03b42`, unsigned, parent `02f6d3b`. Tree `bccb8e2642bdf66e9332abb8ef1d9d88a01dfeeb`. 3 files, +16/-3. Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers.
- Bundle: `pr83-fix-pacman-master-key-ramfs.bundle`, holding `refs/heads/fix/pacman-master-key-ramfs`.

## Steps

1. `git fetch <bundle> fix/pacman-master-key-ramfs:pr83` in a clone of the fork.
2. Check `git rev-parse pr83^{tree}` = `bccb8e2642bdf66e9332abb8ef1d9d88a01dfeeb`, and that `git log --format='%an <%ae>%n%cn <%ce>%n%b' 02f6d3b..pr83` shows one commit with no trailer.
3. Sign without changing the tree or the message: `git checkout pr83 && git commit --amend --no-edit -S<key>`. Then check that `git rev-parse HEAD^{tree}` is still `bccb8e26...`.
4. `git push --force-with-lease=fix/pacman-master-key-ramfs:620536335c04cfd69aab21931c25321031aadbee <fork> HEAD:fix/pacman-master-key-ramfs`.
5. Title: replace it with the line in `title.txt`. It changes from `arch-chroot-lite: keep pacman master key out of the image [sec:high]` to `arch-chroot-lite: keep the pacman secret key out of the image [sec:high]`, the new commit subject plus the unchanged tag.
6. Body: replace it with `body.md`, after the publisher has put the proof permalink in place of `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b9f728255137810ddc244d1de4b39f5a2d9d6c43/proofs/QubesOS__qubes-builder-archlinux__83/README.md`.
7. No reply: nobody asked for this change (no comments, no reviews).

The shape review of this exact tree is in COUNCIL/RESUBMIT-V3-builder-archlinux-PR-83-shape/round-1/.
