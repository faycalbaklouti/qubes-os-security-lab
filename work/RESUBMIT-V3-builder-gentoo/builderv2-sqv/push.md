# Push plan: new PR to QubesOS/qubes-builderv2 (new-pr, 17 Dec 2026)

- Target: `QubesOS/qubes-builderv2`, base `main` at `a2cc57b26d265c51df23a500dfe864b2065951ec` (2026-12-16, merge of PR 276).
- Fork: `faycalbaklouti/qubes-builderv2` (exists, holds our #272). Branch `install-sequoia-sqv`, absent from the fork at 01:5x UTC (`git ls-remote`).
- One commit, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers: `3cc781773c2f1f77f4021543c3384c6fe8a08a61` `Install 'sequoia-sqv' in build container`, tree `c73edfb3137a0aaf46b981693fb4743871b6f672`. 3 files changed, 3 insertions(+).
- Bundle: `builderv2-install-sequoia-sqv.bundle`, ref `refs/heads/install-sequoia-sqv` at `3cc7817`, prerequisite `a2cc57b`; sha256 in the queue item.

## Steps

1. Fetch the bundle into a clone that has `main`, and check that the head tree is `c73edfb3137a0aaf46b981693fb4743871b6f672` and that the commit has no trailers.
2. Sign the commit without changing its tree or message (`post_apply.py` rebuilds it), then check the tree again.
3. Push to `faycalbaklouti/qubes-builderv2` branch `install-sequoia-sqv`.
4. Open the PR against `main` with the title in `title.txt` and the body `body.md`, after `PROOF_URL` is filled in.

Then QubesOS/qubes-builder-gentoo#15 and the reply follow (items `RESUBMIT-V3-builder-gentoo-PR-15-sqv` and `RESUBMIT-V3-builder-gentoo-PR-15-sqv-reply`). Their `BUILDERV2_PR_URL` placeholder is filled in from this item's done marker.

The shape review of this exact tree is `COUNCIL/RESUBMIT-V3-builder-gentoo-builderv2-sqv-shape/round-1/` (verdict ship, `TREE` holds the hash).
