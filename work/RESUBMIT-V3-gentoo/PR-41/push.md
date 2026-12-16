# push.md: QubesOS/qubes-gentoo#41 (pr-revision)

The branch is replaced by one new commit. Its code was rewritten in this lane and is narrowed to the eclass security fix. The title and the body change too. Nobody commented on or reviewed the PR, so there is no reply.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-gentoo/pull/41 |
| head branch | `fix/qubes-eclass-tag-verify-and-netvm` on the fork `faycalbaklouti/qubes-gentoo` |
| base | `release4.2`, at `b166e1731e5b38e12c57035559d253662f65448b` (`git ls-remote`, 16 Dec 04:29Z); the new commit's parent |
| PR head seen | `e122cb9e8a275d43650d4383d6d5c4b396b425f0`: GitHub snapshot of 03:03Z, and `git ls-remote` of `refs/pull/41/head` and of the fork branch at 04:29Z |
| new commit | `08a4d7ec2d8cd020cd0e47357e0565c4cab6c40c`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `3a34d48e68638974edfc95607c21bf510a1679ee`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-gentoo-PR-41/round-3/TREE`) |
| bundle | `qubes-gentoo-41-v2.bundle` (sha256 `0e8954a81be3cd669142e7ff0f78ee0ef317d893e25c35af06850e766f12113c`): `refs/heads/fix/qubes-eclass-tag-verify-and-netvm` at `08a4d7e`, prerequisite `b166e17`; checked in a fresh clone of upstream (`bundle-verify.txt`) |
| title | `title.txt`: `qubes.eclass: check the signed release name on HEAD [sec:low]` (was `qubes.eclass: verify requested tag directly and fix netvm [sec:low]`) |
| body | `body.md`, which replaces the whole description; the publisher replaces `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/91d938bee4e95604a673e5e0dac380bff62632fd/proofs/QubesOS__qubes-gentoo__41-tagcheck-20261216/README.md` with the proof permalink |

What changes on the branch:

| | Commits | `git diff --shortstat` against `b166e17` |
|---|---|---|
| now (`e122cb9`) | 3: the eclass fix, the gentoo-minimal net qube ebuild change, the `/etc` cleanup fix | 2 files changed, 81 insertions(+), 32 deletions(-) |
| after the push (`08a4d7e`) | 1: the eclass fix only | 1 file changed, 8 insertions(+), 2 deletions(-) |

The two ebuild commits leave the PR because they are non-security changes found by code analysis. They are kept in the lane's tracker note (`TRACKER-NOTE-gentoo-net-qube.md`).

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-gentoo refs/pull/41/head refs/heads/release4.2
# refs/pull/41/head  e122cb9e8a275d43650d4383d6d5c4b396b425f0
# release4.2         b166e1731e5b38e12c57035559d253662f65448b
```

Also check that #41 still has no comment, review or label by anyone else. There were none in the snapshot of 16 Dec 03:03Z (PR `updatedAt` 2026-12-14T21:05:37Z, our title and paragraph edit). If `release4.2` changed `eclass/qubes.eclass` or a maintainer commented, hold the item.

The push: sign the one commit with the same tree and message, then push it to `faycalbaklouti/qubes-gentoo` with `--force-with-lease=refs/heads/fix/qubes-eclass-tag-verify-and-netvm:e122cb9e8a275d43650d4383d6d5c4b396b425f0`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `3a34d48e68638974edfc95607c21bf510a1679ee`. Then set the title and the body in place, with no comment.

Related item: the queued issue edit `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387` was written against this PR's old head. Two of its lines go stale once this revision is pushed:

- "The PR also covers the `gentoo-minimal` net qube problem." is no longer true.
- "At e122cb9, the check rejects the moved tag and accepts the signed release tag." names the old head, and its "With the fix" fold quotes `die: Tag header mismatch for v4.2.38 (got '')!`. With the new head, the issue's steps print `die: Signature verification failed!`. The signed release tag is accepted only when it is checked out, as Portage does (`issue-repro.log` on this PR's proof page).

If that issue edit isn't posted yet, it needs those two lines brought up to date, or this PR pushed after it with a short fix-up of the issue body. That is the orchestrator's call. This lane didn't touch the other lane's item.
