# Push instructions for QubesOS/qubes-core-admin#1019

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1019 |
| Head branch | `api-empty-payload-set` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `4ab58507bd9bac597ef6651150616e58ef10f0b0` (GitHub snapshot of 16 Dec 07:20 UTC and `git ls-remote` at 08:02 UTC) |
| Bundle | `qubes-core-admin-1019.bundle`, sha256 `85cff7074a4f9ea2c1c3ddbc509543e18621dc38a623d492973117f4d736592d` |
| Ref in the bundle | `refs/heads/api-empty-payload-set` = `b89a29e0a9fc3627de63c93072ac6a73d531d128` (unsigned) |
| Base | `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` (upstream main); the branch merges into main `fb2b66d8` without a conflict |
| Tree that the shape review judged | `47280d1d9b50bb7daa09331e68da5c96b7bbaebe` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-4-PR-1019/round-2` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | new: `Allow empty payload in firewall.Set and notes.Set [bug:mid]` (`title.txt`; was `api/admin: allow an empty payload for firewall.Set and notes.Set [bug:mid]`) |

| Commit | Subject |
|---|---|
| 7539c660d53c41fe9eb2da6fadb9d0665b2affd0 | Allow empty payload in firewall.Set and notes.Set |
| b89a29e0a9fc3627de63c93072ac6a73d531d128 | tests: set an empty firewall rule list and empty notes |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1019.bundle
   git fetch qubes-core-admin-1019.bundle refs/heads/api-empty-payload-set
   git rev-parse FETCH_HEAD^{tree}        # must print 47280d1d9b50bb7daa09331e68da5c96b7bbaebe
   git log --format='%an <%ae>%n%B' d6f47cb426bfe65aff8cc444d37cde7e147d5c3d..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `47280d1d9b50bb7daa09331e68da5c96b7bbaebe`.
4. Push once, with `--force-with-lease=api-empty-payload-set:4ab58507bd9bac597ef6651150616e58ef10f0b0`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-admin__1019-commits/README.md.
6. Set the title from `title.txt` and the body from `body.md`. No comment goes with the push.

## Checks already done

- The tree is the tree of the held rework (lane RESUBMIT-CODE-core-admin-w2c, held item RESUBMIT-CODE-core-admin-w2c-1019); only the commit layout and the tests commits' messages are new.
- `style-check --kind commit-msg` on every message and `--kind shape` on the branch: 0 failures (WARNs answered in NOTES.md).
- CI's commands on main and on each commit in a Fedora 41 container: the same 50 failing test IDs everywhere (storage tests that need mkfs); pylint, mypy and black pass.
- Unit arms: the new tests fail with main's code, pass on the final tree, fail with the fix reverted, and pass on the branch merged into main fb2b66d8.
- `style-check --kind pr-body` on `body.md` with the new title: 0 failures.
