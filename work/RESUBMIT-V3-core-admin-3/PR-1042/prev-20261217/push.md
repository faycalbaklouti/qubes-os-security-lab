# Push instructions for QubesOS/qubes-core-admin#1042 (revision of 17 Dec 2026)

Written 17 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1042 |
| Head branch | `fix/firewall-drop-on-disconnect` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `8cde6933e5003ff9800e6176786d2b42bac41fc8` (GitHub snapshot of 17 Dec 20:11 UTC; open, mergeable, codecov bot only) |
| Bundle | `qubes-core-admin-1042.bundle`, sha256 `96e32fd1d316589dd2c0e642f7cdb2d70d99deb95f6f48fccddd6fae346d697b` |
| Ref in the bundle | `refs/heads/fix/firewall-drop-on-disconnect` = `fe27dd8971f53f322615c8840d80a31fc3d9de17` (unsigned) |
| Base | `fb2b66d8a11b8d11ded97decce978ce9b18c6f28` (upstream main) |
| Tree that the shape review judged | `c99659fdfbbbe644b0310bbbd680854e79c9cfce` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-3-PR-1042-setmove-shape/round-3` (ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | unchanged: `Block a qube's address in the netvm it leaves [sec:low]` |

| # | Commit | Subject |
|---|---|---|
| 1 | `370d594218154c094c4f1b8b1fe9e278af09ab78` | Block a qube's address in the netvm it leaves |
| 2 | `fe27dd8971f53f322615c8840d80a31fc3d9de17` | tests: check the rules left in a qube's old netvm |

The branch conflicts with the draft PR "Detach the old net qube in property-set:netvm" (queue item RESUBMIT-V3-core-admin-1029-ben2-move-pr, head 8bea6f57) in `qubes/vm/mix/net.py` (`git merge-tree`). The body names that PR through `MOVE_PR_URL` and offers to rebase whichever is merged second, so this item goes after that PR is open. The earlier records also name overlaps with #999 (tests file) and #1011 (net.py).

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1042.bundle
   git fetch qubes-core-admin-1042.bundle refs/heads/fix/firewall-drop-on-disconnect
   git rev-parse FETCH_HEAD^{tree}        # must print c99659fdfbbbe644b0310bbbd680854e79c9cfce
   git log --format='%an <%ae>%n%B' fb2b66d8a11b8d11ded97decce978ce9b18c6f28..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `c99659fdfbbbe644b0310bbbd680854e79c9cfce`.
4. Push once, with `--force-with-lease=fix/firewall-drop-on-disconnect:8cde6933e5003ff9800e6176786d2b42bac41fc8`.
5. Publish the proof folder named in the item's `proof`. That fills PROOF_URL in `body.md`. Fill MOVE_PR_URL with the move PR's URL (`fill_links`).
6. Set the body from `body.md`; the title stays as it is. No comment goes with the push: nobody on #1042 asked for the change, and the reply about it on #1029 belongs to the move PR's items.

## Checks already done

- Plan, patch and shape councils (GPT 6.3 Astra): plan clean at round 3, patch clean at round 3, shape ship at round 3 on this tree.
- `style-check --kind commit-msg`: 0 failures, 0 warnings on both messages. `--kind shape`: 0 failures, WARN `size` (63 changed non-test lines, reason in DECISION.md and the shape context).
- CI's commands on main and on each commit, one run at a time in the Fedora 41 test container: the same 50 failing test IDs (storage tests); pylint, mypy and black pass.
- Unit arms in `qubes/tests/vm/mix/net.py`: 16 passed on this tree; 2 failed each with main's code, the PR's previous fix, and a naive move of the write.
- Live on bare-metal Qubes OS 4.3.2 (KSM off): stock 4.3.53, then this fix on 4.3.53, then stock again; regression checks passed on both packages. `rpm -V` was clean at the end, no test qube was left and the host lock was released.
- `style-check --kind pr-body` on `body.md`: 0 failures. WARN W12 is the cutter's wording, kept because the round is cut-only. WARN S6 is the fixed one-sentence disclosure.
