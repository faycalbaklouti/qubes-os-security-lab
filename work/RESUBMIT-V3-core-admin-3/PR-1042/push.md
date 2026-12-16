# Push instructions for QubesOS/qubes-core-admin#1042

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1042 |
| Head branch | `fix/firewall-drop-on-disconnect` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `167f7fd17b5a506687b4d81a50f9180a13388415` (GitHub snapshot of 16 Dec 03:03 UTC and `git ls-remote` at 03:47 UTC) |
| Bundle | `qubes-core-admin-1042.bundle`, sha256 `8af7fe328c7bbfde9fb9ba872cbb010061c4b017277e877fe049550bc90acde7` |
| Ref in the bundle | `refs/heads/fix/firewall-drop-on-disconnect` = `b2fcac119bafd1b1b9841b6c2035532be45907f3` (unsigned) |
| Base | `fb2b66d8a11b8d11ded97decce978ce9b18c6f28` (upstream main); the branch merges into main `fb2b66d8` without conflict |
| Tree that the shape review judged | `4477a14e58ac02753aea19fa88c1c6c8ccb3b155` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-3-PR-1042-shape/round-1` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | unchanged: `Block a qube's address in the netvm it leaves [sec:low]` |

| # | Commit | Subject |
|---|---|---|
| 1 | `d70f1eb0dbc427e36167f71e76a93b38e12effd2` | Block a qube's address in the netvm it leaves |
| 2 | `b2fcac119bafd1b1b9841b6c2035532be45907f3` | tests: check the rules left in a qube's old netvm |

The branch conflicts with QubesOS/qubes-core-admin#999 in `qubes/tests/vm/mix/net.py` (both add a test after `test_180_shutdown`) and, as the earlier item recorded, with QubesOS/qubes-core-admin#1011 in `qubes/vm/mix/net.py`; whichever is merged second needs a rebase.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1042.bundle
   git fetch qubes-core-admin-1042.bundle refs/heads/fix/firewall-drop-on-disconnect
   git rev-parse FETCH_HEAD^{tree}        # must print 4477a14e58ac02753aea19fa88c1c6c8ccb3b155
   git log --format='%an <%ae>%n%B' fb2b66d8a11b8d11ded97decce978ce9b18c6f28..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `4477a14e58ac02753aea19fa88c1c6c8ccb3b155`.
4. Push once, with `--force-with-lease=fix/firewall-drop-on-disconnect:167f7fd17b5a506687b4d81a50f9180a13388415`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a2833b42918fd481f3da924b05969c0d3da98f29/proofs/QubesOS__qubes-core-admin__1042-commits/README.md.
6. Set the body from `body.md`; the title stays as it is. No comment goes with the push.

## Checks already done

- The final tree is the tree of the PR's current head `167f7fd1`; only the commits change (one becomes two). The live package's `qubes/vm/mix/net.py` (sha256 `e2c678b9...`) equals v4.3.53 with this fix commit applied.
- `style-check --kind commit-msg`: 0 failures, 0 warnings on both messages. `--kind shape`: 0 failures, WARN `size` (46 changed non-test lines), answered in NOTES.md.
- CI's commands on main `fb2b66d8` and on each commit, one run at a time in the Fedora 41 test container: the same 50 failing test IDs (storage tests); pylint, mypy and black clean.
- Unit arms in `qubes/tests/vm/mix/net.py`: 2 failed with main's code, 15 passed on the final tree, the same 2 failed with the fix commit reverted.
- `style-check --kind pr-body --sec` on `body.md`: 0 failures, 0 warnings.
