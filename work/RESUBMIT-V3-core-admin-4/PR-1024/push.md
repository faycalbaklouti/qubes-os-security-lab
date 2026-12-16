# Push instructions for QubesOS/qubes-core-admin#1024

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1024 |
| Head branch | `fix/backup-target-vm-hang` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `255e6b4fd54d8cf0d7dda82e5ff7d8394370e1b1` (GitHub snapshot of 16 Dec 07:20 UTC and `git ls-remote` at 08:02 UTC) |
| Bundle | `qubes-core-admin-1024.bundle`, sha256 `7511bb4fff18a162a813b8e45a3f0f74dbc66a6fa92b34604d087dee96475ffb` |
| Ref in the bundle | `refs/heads/fix/backup-target-vm-hang` = `5aa6725da5f466efad3b9946d57322a8b6356300` (unsigned) |
| Base | `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` (upstream main); the branch merges into main `fb2b66d8` without a conflict |
| Tree that the shape review judged | `250e367ed3c8a4e22a6cd2415d6bbb89cc84184e` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-4-PR-1024/round-3` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | new: `backup: don't hang on failure or cancellation [bug:mid]` (`title.txt`; was `backup: don't hang on errors when writing to a qube [bug:mid]`) |

| Commit | Subject |
|---|---|
| 39af086f4ab6c781ff019c4bc6c8bdfdbe2d36e9 | tests: fail a backup test that doesn't end |
| 9650a7c12d2f95bf74069285b506e4e208cef27c | backup: close the target's stdin before waiting for it |
| 9133321b91a0f6e498eed1f7a3e7e0e5e6f28b5d | tests: check that a failed or cancelled backup ends |
| bcc532785b1b6aaca3301b1f086f6655cfaaac92 | backup: report write errors when the send queue is full |
| 5aa6725da5f466efad3b9946d57322a8b6356300 | tests: write errors end a backup with a full queue |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1024.bundle
   git fetch qubes-core-admin-1024.bundle refs/heads/fix/backup-target-vm-hang
   git rev-parse FETCH_HEAD^{tree}        # must print 250e367ed3c8a4e22a6cd2415d6bbb89cc84184e
   git log --format='%an <%ae>%n%B' d6f47cb426bfe65aff8cc444d37cde7e147d5c3d..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `250e367ed3c8a4e22a6cd2415d6bbb89cc84184e`.
4. Push once, with `--force-with-lease=fix/backup-target-vm-hang:255e6b4fd54d8cf0d7dda82e5ff7d8394370e1b1`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-admin__1024-commits/README.md.
6. Set the title from `title.txt` and the body from `body.md`. No comment goes with the push.

## Checks already done

- The tree is the tree of the held rework (lane RESUBMIT-CODE-core-admin-w2c, held item RESUBMIT-CODE-core-admin-w2c-1024); only the commit layout and the tests commits' messages are new.
- `style-check --kind commit-msg` on every message and `--kind shape` on the branch: 0 failures (WARNs answered in NOTES.md).
- CI's commands on main and on each commit in a Fedora 41 container: the same 50 failing test IDs everywhere (storage tests that need mkfs); pylint, mypy and black pass.
- Unit arms: the new tests fail with main's code, pass on the final tree, fail with the fix reverted, and pass on the branch merged into main fb2b66d8.
- `style-check --kind pr-body` on `body.md` with the new title: 0 failures.
