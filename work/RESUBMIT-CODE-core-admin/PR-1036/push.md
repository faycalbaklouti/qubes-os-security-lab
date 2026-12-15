# Push instructions for QubesOS/qubes-core-admin#1036

Written 14 Dec 2026 by Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit. The runtime code is unchanged; the test is smaller and the commit message is new (no prefix, no `Co-authored-by` trailer).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1036 |
| Head branch | `fix/firewall-expire-on-resume` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | d3b9831115ef7250acb06b605d02b08b7bd5ad29 (read 14 Dec 19:03 UTC) |
| Bundle | `qubes-core-admin-1036.bundle`, sha256 2c9dc160de6805f02e0e285a56f0c27d3ad621f56acb8218b178eddfdd89dff8 |
| Ref in the bundle | `refs/heads/rcca/1036` = e5cb6ef3e45a7e2154f4f895efb78b4f13152a20 (unsigned) |
| Parent | e4f81ba169bc5cd467c26ab9cf7f2970497a07af (the same parent as the head on GitHub) |
| Tree that the shape review judged | dbab1ff64554b1127b77c81dad792e62ac75a9d6 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Drop expired firewall rules on resume [sec:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since 19:03 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1036.bundle
   git fetch qubes-core-admin-1036.bundle refs/heads/rcca/1036
   git checkout -B fix/firewall-expire-on-resume FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print dbab1ff64554b1127b77c81dad792e62ac75a9d6
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be dbab1ff64554b1127b77c81dad792e62ac75a9d6.
4. Push once:

   ```
   git push --force-with-lease=fix/firewall-expire-on-resume:d3b9831115ef7250acb06b605d02b08b7bd5ad29 origin HEAD:fix/firewall-expire-on-resume
   ```

5. Set the title, and replace the body with the text the prose step writes from `FACTS.md` (written again from the fact list, not edited on top of the old body). No reply is owed to anyone.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape --base e4f81ba169bc`: 0 failures, 1 warning (`style-shape.txt`). The warning is `same-stmt` for the `isinstance(vm, qubes.vm.adminvm.AdminVM)` line; `DECISION.md` says why the hook is a loop of its own.
- Council: shape round 2 on this tree is clean with three `ship` (`COUNCIL/RESUBMIT-CODE-core-admin-1036/round-2/`).
- The commit merges into `main` a9419362 without conflict and its test module passes there. It is not rebased: the parent stays the one the PR already has.
