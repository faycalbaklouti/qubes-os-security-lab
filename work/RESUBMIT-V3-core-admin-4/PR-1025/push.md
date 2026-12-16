# Push instructions for QubesOS/qubes-core-admin#1025

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1025 |
| Head branch | `fix/created-by-removed-qube` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `bc55cf91dba9c4b28ac34f69a7c41f9a56e27db7` (GitHub snapshot of 16 Dec 07:20 UTC and `git ls-remote` at 08:02 UTC) |
| Bundle | `qubes-core-admin-1025.bundle`, sha256 `3e1fc7b48cd17518cabe65cccab607ca8b8146b5efb5b87e76bfb61d29cecf0e` |
| Ref in the bundle | `refs/heads/fix/created-by-removed-qube` = `fefba24d29fe54a92bfb38201c3f2c0ae6d08fa2` (unsigned) |
| Base | `a9419362d5b9acfb72f855c8037f8d7323180505` (upstream main); the branch merges into main `fb2b66d8` without a conflict |
| Tree that the shape review judged | `5faa45102323a06f4dcb519afae1453f47b8c6f8` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-4-PR-1025/round-2` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | new: `Tolerate created-by-* tags naming removed qubes [bug:mid]` (`title.txt`; was `Tolerate created-by-* tags of removed qubes, don't copy them to disposables [bug:mid]`) |

| Commit | Subject |
|---|---|
| cab7d9b6bff8622655bdba0fc593e3b906bf2a39 | Tolerate created-by-* tags naming removed qubes |
| fefba24d29fe54a92bfb38201c3f2c0ae6d08fa2 | tests: add created-by-* tags that name removed qubes |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1025.bundle
   git fetch qubes-core-admin-1025.bundle refs/heads/fix/created-by-removed-qube
   git rev-parse FETCH_HEAD^{tree}        # must print 5faa45102323a06f4dcb519afae1453f47b8c6f8
   git log --format='%an <%ae>%n%B' a9419362d5b9acfb72f855c8037f8d7323180505..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `5faa45102323a06f4dcb519afae1453f47b8c6f8`.
4. Push once, with `--force-with-lease=fix/created-by-removed-qube:bc55cf91dba9c4b28ac34f69a7c41f9a56e27db7`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-admin__1025-commits/README.md.
6. Set the title from `title.txt` and the body from `body.md`. No comment goes with the push.
7. Not part of this item: our comments on QubesOS/qubes-issues#8618, #9963 and #9256 describe the dropped second commit and need an edit in place (SUMMARY.md of the lane).

## Checks already done

- The tree is the tree of the held rework (lane RESUBMIT-CODE-core-admin-w2d, held item RESUBMIT-CODE-core-admin-w2d-1025); only the commit layout and the tests commits' messages are new.
- `style-check --kind commit-msg` on every message and `--kind shape` on the branch: 0 failures (WARNs answered in NOTES.md).
- CI's commands on main and on each commit in a Fedora 41 container: the same 50 failing test IDs everywhere (storage tests that need mkfs); pylint, mypy and black pass.
- Unit arms: the new tests fail with main's code, pass on the final tree, fail with the fix reverted, and pass on the branch merged into main fb2b66d8.
- `style-check --kind pr-body` on `body.md` with the new title: 0 failures.
