# Push instructions for QubesOS/qubes-core-admin#1014

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1014 |
| Head branch | `fix/dispvm-sync-audiovm-guivm-tags` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `2e89e6fd39d43f5c2b0946dc061078a65109c60f` (GitHub snapshot of 16 Dec 03:03 UTC and `git ls-remote` at 03:47 UTC) |
| Bundle | `qubes-core-admin-1014.bundle`, sha256 `0b8863d051e9328e1b4e3fa245677ccaae0d14da5957efb89c7c129dd86357de` |
| Ref in the bundle | `refs/heads/fix/dispvm-sync-audiovm-guivm-tags` = `083173d33dc6fa2840199921569a032caf66321d` (unsigned) |
| Base | `54618967645f712a6cab3f412b29584d8a2a75d1` (upstream main); the branch merges into main `fb2b66d8` without conflict |
| Tree that the shape review judged | `6481b6cfc5c12111088e94703c57c7fae01bc475` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-3-PR-1014-shape/round-1` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | new: `Sync guivm and audiovm tags after cloning properties [sec:low]` (`title.txt`; was `ext: sync guivm/audiovm tags when cloning properties [bug:mid]`) |

| # | Commit | Subject |
|---|---|---|
| 1 | `01382c70d9705096a724d703b2c85ba683fd3c47` | Sync guivm and audiovm tags after cloning properties |
| 2 | `083173d33dc6fa2840199921569a032caf66321d` | tests: check guivm and audiovm tags of new disposables |

Kind changes from `[bug:mid]` to `[sec:low]` (DECISION.md, plan round 2). QubesOS/qubes-issues#11371 (ours) still carries `[bug:mid]`; its title and Brief summary need the same change in a separate edit.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1014.bundle
   git fetch qubes-core-admin-1014.bundle refs/heads/fix/dispvm-sync-audiovm-guivm-tags
   git rev-parse FETCH_HEAD^{tree}        # must print 6481b6cfc5c12111088e94703c57c7fae01bc475
   git log --format='%an <%ae>%n%B' 54618967645f712a6cab3f412b29584d8a2a75d1..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `6481b6cfc5c12111088e94703c57c7fae01bc475`.
4. Push once, with `--force-with-lease=fix/dispvm-sync-audiovm-guivm-tags:2e89e6fd39d43f5c2b0946dc061078a65109c60f`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/97ee1688903b584eee2f43ebc568de025760d07d/proofs/QubesOS__qubes-core-admin__1014-r2/README.md.
6. Set the title from `title.txt` and the body from `body.md`. No comment goes with the push.

## Checks already done

- The tree is the tree of the earlier rework `cd7808ed` (lane RESUBMIT-CODE-core-admin-w2b), which the live run of 14 Dec tested (installed file hashes match the final tree).
- `style-check --kind commit-msg` on both messages: 0 failures, 0 warnings. `--kind shape`: 0 failures, 0 warnings.
- CI's commands on main and on each commit in the Fedora 41 test container: the same 50 failing test IDs everywhere (storage tests the container can't run); pylint, mypy and black clean.
- Unit arms: `test_120` and `test_121` fail with main's code, pass on the final tree, fail with the fix commit reverted.
- `style-check --kind pr-body --sec` on `body.md`: 0 failures, 1 WARN (`lead`, answered in NOTES.md).
