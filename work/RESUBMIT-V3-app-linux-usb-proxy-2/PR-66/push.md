# push.md: QubesOS/qubes-app-linux-usb-proxy#66 (pr-revision)

The one commit is split into the fix commit and a test commit. The final tree is unchanged. The PR also gets a new body. Its title stays the same, and nobody asked for the change, so there is no reply.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/66 |
| head branch | `fix/malformed-usb-interfaces` on the fork `faycalbaklouti/qubes-app-linux-usb-proxy` |
| base | `main` (upstream `9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2` on 16 Dec; the commits' parent is `4591e95c053a7092b42cee2216739e1d217ac4e5`, which `main` contains) |
| PR head seen | `2fcea6ecbe568531b8976d9fceede6b59defd54e` (`git ls-remote` of `refs/pull/66/head` and of the fork branch, 16 Dec, and the GitHub snapshot of 06:16Z) |
| new commits | `3f1786d803fd1c826b076cd00d7ab88d4dd34ef5` `q-dev: treat a malformed USB interfaces value as unknown` (core3ext.py, message unchanged), then `9fb3ceb72d632636f627f0aca4c5d2bb483cdf7c` `q-dev: test malformed USB interfaces values` (tests.py). Both are unsigned, with author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no trailers |
| tree | `8de59312baa00ec552cee5e1c11feaf36f6b8895`. It matches `2fcea6e` and the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-app-linux-usb-proxy-2-PR-66/round-2/TREE.txt`) |
| bundle | `fix-malformed-usb-interfaces.bundle` (sha256 `0990f22c17c96110ed94ede35b5cf922ce4d86520311309d3623086d2e0014b8`): `refs/heads/fix/malformed-usb-interfaces` at `9fb3ceb`, prerequisite `4591e95`. It was verified and fetched in a fresh clone of upstream |
| body | `body.md`, which replaces the whole description. Replace `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-app-linux-usb-proxy__66-commit-split/README.md` with the permalink of the published `proofs/QubesOS__qubes-app-linux-usb-proxy__66-commit-split/README.md` |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-app-linux-usb-proxy refs/pull/66/head   # still 2fcea6ecbe568531b8976d9fceede6b59defd54e
```

Also check that #66 has no comment, review or label by anyone else. The snapshot of 16 Dec 06:16Z had none, and the PR's `updatedAt` is 2026-12-12T16:49:32Z. If a maintainer commented, hold the item.

The push: sign both commits with the same trees and messages, then push with `--force-with-lease=refs/heads/fix/malformed-usb-interfaces:2fcea6ecbe568531b8976d9fceede6b59defd54e`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `8de59312baa00ec552cee5e1c11feaf36f6b8895`. Then set the body in place, with no comment.

The branch is deliberately not rebased onto `main`. `9d4e53d` (the revert of the attachment cache) doesn't touch the interfaces loader or its test. `git merge-tree --write-tree origin/main 9fb3ceb` exits 0, and TC_30 passes with both commits cherry-picked onto `9d4e53d` (16 tests OK, log on the addendum page). Keeping the parent keeps the tree that was tested end to end and shape-reviewed.
