# Push plan: QubesOS/qubes-builder-gentoo#15 (pr-revision, 17 Dec 2026)

- PR: https://github.com/QubesOS/qubes-builder-gentoo/pull/15, head `faycalbaklouti:fix/gentoo-digests-gpg-decrypt`, base `main`.
- Head seen: `b5756abc3267641322f100f8f8ea9de3ed593229` (the 16 Dec revision: one commit, tree `b6937a1`, signed by the judge). The fork branch still pointed there at 01:5x UTC (`git ls-remote`).
- Base: `main` at `c668a7141f33dcf48314ce69541f9b95260cad68`, unchanged upstream since 2023-11-01.
- New branch, two commits, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers:
  1. `6ae2679f8cd725019c4b878e137466bc526087de` `keys: update the Gentoo release keys`, tree `0aada69cda2a7634b375e9e3cddf881db304a240`
  2. `70ce1fc14146dd4d0fa7e05ec947c700673049bf` `prepare-chroot-base: verify stage3 and Portage with sqv`, tree `017814670ccb40beff6083983e95e02f91ef5033`
- `git diff --shortstat main`: 3 files changed, 317 insertions(+), 432 deletions(-). The script is +4 -11; the rest is the key file swap.
- Bundle: `pr15-sqv-fix-gentoo-digests-gpg-decrypt.bundle`, ref `refs/heads/fix/gentoo-digests-gpg-decrypt` at `70ce1fc`, prerequisite `c668a71`; sha256 in the queue item.

## Order

1. First the qubes-builderv2 PR (item `RESUBMIT-V3-builder-gentoo-builderv2-sqv-pr`). The body's `Requires:` line points at it (`https://github.com/QubesOS/qubes-builderv2/pull/277`, filled in by `links_step.py` from that item's done marker).
2. Then this revision.
3. Then the reply (item `RESUBMIT-V3-builder-gentoo-PR-15-sqv-reply`), which links the same PR.
The three items share the proof folder `QubesOS__qubes-builder-gentoo__15-sqv`: publish it once, and the permalink replaces `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0c79018cd922b53c2e16fcc828387c71df1f092d/proofs/QubesOS__qubes-builder-gentoo__15-sqv/README.md` in all three texts.

## Steps

1. `git fetch <bundle> fix/gentoo-digests-gpg-decrypt:pr15` in a clone that has `main`.
2. Check that `git rev-parse pr15^{tree}` is `017814670ccb40beff6083983e95e02f91ef5033`, and that `git log --format='%an <%ae>%n%cn <%ce>%n%b' main..pr15` shows the two commits without trailers.
3. Sign both commits without changing their trees or messages (`resubmit_apply.py` rebuilds and signs every commit between `main` and the bundle head), then check the head tree again.
4. `git push --force-with-lease=fix/gentoo-digests-gpg-decrypt:b5756abc3267641322f100f8f8ea9de3ed593229 <fork> HEAD:fix/gentoo-digests-gpg-decrypt`.
5. Title: the line in `title.txt`. It changes from `prepare-chroot-base: verify the stage3 detached signature [sec:low]` to `prepare-chroot-base: verify stage3 and Portage with sqv [sec:low]`, commit 2's subject plus the unchanged tag.
6. Body: `body.md`, after `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0c79018cd922b53c2e16fcc828387c71df1f092d/proofs/QubesOS__qubes-builder-gentoo__15-sqv/README.md` and `https://github.com/QubesOS/qubes-builderv2/pull/277` are filled in.

The shape review of this exact tree is `COUNCIL/RESUBMIT-V3-builder-gentoo-PR-15-sqv-shape/round-1/` (verdict ship, `TREE` holds the hash).
