# Push instructions for QubesOS/qubes-core-admin#1016

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1016 |
| Head branch | `fix/getdate-timeout-and-singleflight` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `d70e16bf6c64a1f7998ccf8fe920928e2cabef39` (GitHub snapshot of 16 Dec 07:20 UTC and `git ls-remote` at 08:02 UTC) |
| Bundle | `qubes-core-admin-1016.bundle`, sha256 `ad6f7b904f5272414c5f51dafa070b18269b70df2263d8f22e730e747db40b5a` |
| Ref in the bundle | `refs/heads/fix/getdate-timeout-and-singleflight` = `6fdc4cb81fde0996dd0297914f50520ca4a37d39` (unsigned) |
| Base | `54618967645f712a6cab3f412b29584d8a2a75d1` (upstream main); the branch merges into main `fb2b66d8` without a conflict |
| Tree that the shape review judged | `8e99ab47c6b7a3ba9fb8089619dd075f93744a87` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-4-PR-1016/round-2` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | new: `Stop waiting for a clockvm that never answers [bug:mid]` (`title.txt`; was `qubes.GetDate, qvm-sync-clock: add lock and timeout [bug:mid]`) |

| Commit | Subject |
|---|---|
| 1c64fea5ff012d2cdc74f11feb978bc86b95739c | Stop waiting for a clockvm that never answers |
| 6fdc4cb81fde0996dd0297914f50520ca4a37d39 | tests: check that qubes.GetDate and qvm-sync-clock time out |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1016.bundle
   git fetch qubes-core-admin-1016.bundle refs/heads/fix/getdate-timeout-and-singleflight
   git rev-parse FETCH_HEAD^{tree}        # must print 8e99ab47c6b7a3ba9fb8089619dd075f93744a87
   git log --format='%an <%ae>%n%B' 54618967645f712a6cab3f412b29584d8a2a75d1..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `8e99ab47c6b7a3ba9fb8089619dd075f93744a87`.
4. Push once, with `--force-with-lease=fix/getdate-timeout-and-singleflight:d70e16bf6c64a1f7998ccf8fe920928e2cabef39`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-admin__1016-r2/README.md.
6. Set the title from `title.txt` and the body from `body.md`. No comment goes with the push.

## Checks already done

- The tree is the tree of the held rework (lane RESUBMIT-CODE-core-admin-w2b, held item RESUBMIT-CODE-core-admin-w2b-1016); only the commit layout and the tests commits' messages are new.
- `style-check --kind commit-msg` on every message and `--kind shape` on the branch: 0 failures (WARNs answered in NOTES.md).
- CI's commands on main and on each commit in a Fedora 41 container: the same 50 failing test IDs everywhere (storage tests that need mkfs); pylint, mypy and black pass.
- Unit arms: the new tests fail with main's code, pass on the final tree, fail with the fix reverted, and pass on the branch merged into main fb2b66d8.
- `style-check --kind pr-body` on `body.md` with the new title: 0 failures.
