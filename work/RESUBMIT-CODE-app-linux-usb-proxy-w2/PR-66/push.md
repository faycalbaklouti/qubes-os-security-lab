# PR #66: one force-push of the reworded commit

Kind pr-revision (commit message only). Branch `fix/malformed-usb-interfaces` on faycalbaklouti/qubes-app-linux-usb-proxy, now at 2fcea6ecbe568531b8976d9fceede6b59defd54e. Replace it with the one commit in qubes-app-linux-usb-proxy-66.bundle.

- New commit 75b247b83b60639bb7cb251dd42f3c48328174e3, parent 4591e95c053a7092b42cee2216739e1d217ac4e5 (the PR's base; no rebase: CI tests the PR merged with main, and `git merge-tree --write-tree origin/main` is clean with tree 5144ed37).
- Tree 8de59312baa00ec552cee5e1c11feaf36f6b8895, the same as the PR head now and the tree of the shape rounds. Only the commit message changed (one clause, commit-message.txt).
- Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, author date 2026-12-12T17:48:34+01:00 kept, no trailers, unsigned.

Steps:
1. `git fetch qubes-app-linux-usb-proxy-66.bundle fix/malformed-usb-interfaces`, then `git checkout -B fix/malformed-usb-interfaces FETCH_HEAD` in a clone that has 4591e95c.
2. Sign without changing the tree: `git commit --amend --no-edit -S<key C639016166787AC6>`, then check that `git rev-parse HEAD^{tree}` prints 8de59312baa00ec552cee5e1c11feaf36f6b8895 and `git log -1 --format=%B` equals commit-message.txt.
3. Re-read PR #66 first. Push only if its head is still 2fcea6ec and nobody reviewed or commented: `git push --force-with-lease=fix/malformed-usb-interfaces:2fcea6ecbe568531b8976d9fceede6b59defd54e <fork remote> fix/malformed-usb-interfaces`.
4. Then the description edit from FACTS.md (see the queue item).
