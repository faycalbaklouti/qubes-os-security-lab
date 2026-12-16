# Push instructions for QubesOS/qubes-core-admin#1022

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1022 |
| Head branch | `fix/admin-events-features-request` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `c15d3ca229fe20f78dc8081f69bd0a73686f367f` (GitHub snapshot of 16 Dec 07:20 UTC and `git ls-remote` at 08:02 UTC) |
| Bundle | `qubes-core-admin-1022.bundle`, sha256 `7f132cf2ca81967b72bcb86cb3cc12eb305eecf7b3cdec34a5311d62923649ea` |
| Ref in the bundle | `refs/heads/fix/admin-events-features-request` = `4169ccc37b569123fa6779aebaa2700849bcea3c` (unsigned) |
| Base | `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` (upstream main); the branch merges into main `fb2b66d8` without a conflict |
| Tree that the shape review judged | `6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-4-PR-1022/round-2` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | new: `api/admin: do not send features-request on admin.Events [bug:mid]` (`title.txt`; was `api/admin: don't send features-request on admin.Events [bug:mid]`) |

| Commit | Subject |
|---|---|
| 15f36f0969ea9c8755c6cfa96f3546b87a6d12ed | api/admin: do not send features-request on admin.Events |
| 4169ccc37b569123fa6779aebaa2700849bcea3c | tests: check that admin.Events skips features-request |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1022.bundle
   git fetch qubes-core-admin-1022.bundle refs/heads/fix/admin-events-features-request
   git rev-parse FETCH_HEAD^{tree}        # must print 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265
   git log --format='%an <%ae>%n%B' d6f47cb426bfe65aff8cc444d37cde7e147d5c3d..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265`.
4. Push once, with `--force-with-lease=fix/admin-events-features-request:c15d3ca229fe20f78dc8081f69bd0a73686f367f`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-admin__1022-commits/README.md.
6. Set the title from `title.txt` and the body from `body.md`. No comment goes with the push.

## Checks already done

- The tree is the tree of the held rework (lane RESUBMIT-CODE-core-admin-w2c, held item RESUBMIT-CODE-core-admin-w2c-1022); only the commit layout and the tests commits' messages are new.
- `style-check --kind commit-msg` on every message and `--kind shape` on the branch: 0 failures (WARNs answered in NOTES.md).
- CI's commands on main and on each commit in a Fedora 41 container: the same 50 failing test IDs everywhere (storage tests that need mkfs); pylint, mypy and black pass.
- Unit arms: the new tests fail with main's code, pass on the final tree, fail with the fix reverted, and pass on the branch merged into main fb2b66d8.
- `style-check --kind pr-body` on `body.md` with the new title: 0 failures.
