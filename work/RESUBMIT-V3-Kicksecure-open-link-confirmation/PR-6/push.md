# push.md: Kicksecure/open-link-confirmation#6 (pr-revision)

One new commit replaces the PR's single commit, and the body is replaced. The title doesn't change. Nobody asked for a change, so there's no reply.

| | |
|---|---|
| PR | https://github.com/Kicksecure/open-link-confirmation/pull/6 |
| head branch | `fix/reject-leading-dash-arguments` on the fork `faycalbaklouti/open-link-confirmation` |
| base | `master`, `064fb33cfbbfd9559f4fcdc9e07a482280eff0c3` (`git ls-remote`, 16 Dec 2026 05:2x UTC), the new commit's parent |
| PR head seen | `8342bc5541e3d5b89f6940d4abe7a580aac7bc37` (`git ls-remote refs/pull/6/head` and the GitHub snapshot of 16 Dec 05:11Z) |
| new commit | `41ff6c8e465c6ae383313b63783859d38c14015d`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `85d1885197c24e7147d31867289de7e482fe67f8`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6/round-2/TREE.txt`) |
| bundle | `open-link-confirmation-6-v3.bundle` (sha256 `3b111246fe0f7f0dfca19af654046f40964b5befa773531008c7d97de40ff8f6`): `refs/heads/fix/reject-leading-dash-arguments` at `41ff6c8`, prerequisite `064fb33`; verified and fetched in a fresh clone of upstream |
| diff against base | before `1 file changed, 24 insertions(+), 1 deletion(-)`, after `1 file changed, 19 insertions(+), 1 deletion(-)` |
| body | `body.md`, which replaces the whole description |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/Kicksecure/open-link-confirmation refs/pull/6/head      # still 8342bc5541e3d5b89f6940d4abe7a580aac7bc37
git ls-remote https://github.com/Kicksecure/open-link-confirmation refs/heads/master     # still 064fb33c..., else check the script didn't change
```

Also check that #6 still has no comment, review or label by anyone else. If a maintainer commented or `master` changed `usr/libexec/open-link-confirmation/open-link-confirmation`, hold the item.

The push: sign the one commit with the same tree and message, then push it with `--force-with-lease=refs/heads/fix/reject-leading-dash-arguments:8342bc5541e3d5b89f6940d4abe7a580aac7bc37`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `85d1885197c24e7147d31867289de7e482fe67f8`. Then replace the body in place, with no comment.

The organisation's PR template has a "Legal agreements accepted" checkbox. The body leaves it out, because ticking it is the account owner's statement (the current body doesn't have it either). If the user wants it, they add it themselves.
