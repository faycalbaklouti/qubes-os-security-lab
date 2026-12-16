# Push plan: QubesOS/qubes-builder-gentoo#15 (pr-revision)

- PR: https://github.com/QubesOS/qubes-builder-gentoo/pull/15, head `faycalbaklouti:fix/gentoo-digests-gpg-decrypt`, base `main`.
- Head seen: `5c2610a7e874e20bcc5ab2759721cc1f8283ed2c`, one commit, 2 files, +13/-5. Gemini models wrote it (RESUBMIT-ATTRIB/attribution.json); it is replaced, not reused.
- Base: `main` at `c668a7141f33dcf48314ce69541f9b95260cad68`, still the upstream head on 16 Dec 2026.
- New branch: one commit `b13bab7ab0d407cd889f24cf5b5d60e418175972`, unsigned, parent `c668a71`, tree `b6937a1adf93d5292b611e054cf9538627e04ef4`. 1 file, +2/-8. Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers.
- Bundle: `pr15-fix-gentoo-digests-gpg-decrypt.bundle`, holding `refs/heads/fix/gentoo-digests-gpg-decrypt` (sha256 in the queue item notes).

## Steps

1. `git fetch <bundle> fix/gentoo-digests-gpg-decrypt:pr15` in a clone of the fork.
2. Check that `git rev-parse pr15^{tree}` is `b6937a1adf93d5292b611e054cf9538627e04ef4`, and that `git log --format='%an <%ae>%n%cn <%ce>%n%b' c668a71..pr15` shows one commit with no trailer.
3. Sign without changing the tree or the message: `git checkout pr15 && git commit --amend --no-edit -S<key>`. Then check that `git rev-parse HEAD^{tree}` is still `b6937a1a...`.
4. `git push --force-with-lease=fix/gentoo-digests-gpg-decrypt:5c2610a7e874e20bcc5ab2759721cc1f8283ed2c <fork> HEAD:fix/gentoo-digests-gpg-decrypt`.
5. Title: replace it with the line in `title.txt`. It changes from `prepare-chroot-base: use HTTPS and parse gpg --decrypt [sec:low]` to `prepare-chroot-base: verify the stage3 detached signature [sec:low]`, the new commit subject plus the unchanged tag.
6. Body: replace it with `body.md`, after the publisher has put the proof permalink in place of `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-builder-gentoo__15-detached-signature/README.md`.
7. Reply: post `reply.txt` as a top-level comment after the push. It answers DemiMarie's question of 14 Dec ("Should Sequoia be used instead?"), which our comment of 14 Dec 19:20 UTC turned back to her as a choice she hasn't made. It says which option this revision takes.

The shape review of this exact tree is in COUNCIL/RESUBMIT-V3-builder-gentoo-PR-15-shape/round-2/ (round 1 reviewed an earlier tree and said shrink).
