# Push instructions for QubesOS/qubes-core-admin#1042 (revision of 18 Dec 2026)

Written 18 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1042 |
| Head branch | `fix/firewall-drop-on-disconnect` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `8cde6933e5003ff9800e6176786d2b42bac41fc8` (GitHub snapshot of 18 Dec 01:29 UTC; open, codecov bot only, no review) |
| Bundle | `qubes-core-admin-1042-rev-g.bundle`, sha256 `2c5d749f6d271a21c25e57a5c4dfd83267509cb87c8f762cf58286934dc59e37` |
| Ref in the bundle | `refs/heads/fix/firewall-drop-on-disconnect` = `9bcf46d5f24e85b348c9967709005642e3c5be31` (unsigned) |
| Base | `fb2b66d8a11b8d11ded97decce978ce9b18c6f28` (upstream main) |
| Tree that the shape review judged | `cf760e768b256e5bb14eeb5b5e765e9f974e42ba` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-3-PR-1042-rule1044-shape/round-1` (ship, TREE.txt) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | unchanged: `Block a qube's address in the netvm it leaves [sec:low]` |

| # | Commit | Subject |
|---|---|---|
| 1 | `a864a366078971ecaa79c48cfbb871ed739de5cb` | Block a qube's address in the netvm it leaves |
| 2 | `9bcf46d5f24e85b348c9967709005642e3c5be31` | tests: check the rules left in a qube's old netvm |

This branch conflicts with #1044 ("Detach the old net qube in property-set:netvm", draft, head 21dfb6c8) in `qubes/vm/mix/net.py` and `qubes/tests/app.py` (`git merge-tree`). The body names #1044 directly and offers to rebase whichever is merged second. It no longer waits for the move PR: that PR is #1044, open.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1042-rev-g.bundle
   git fetch qubes-core-admin-1042-rev-g.bundle refs/heads/fix/firewall-drop-on-disconnect
   git rev-parse FETCH_HEAD^{tree}        # must print cf760e768b256e5bb14eeb5b5e765e9f974e42ba
   git log --format='%an <%ae>%n%B' fb2b66d8a11b8d11ded97decce978ce9b18c6f28..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `cf760e768b256e5bb14eeb5b5e765e9f974e42ba`.
4. Push once, with `--force-with-lease=fix/firewall-drop-on-disconnect:8cde6933e5003ff9800e6176786d2b42bac41fc8`.
5. Publish the proof folder named in the item's `proof`. That fills https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6d65bdcbb1303cade99ccb767e2e8cb84f53dd4e/proofs/QubesOS__qubes-core-admin__1042-rule1044/README.md in `body.md`.
6. Set the body from `body.md`; the title stays as it is. No comment goes with the push: nobody on #1042 asked for the change. ben-grande's point is on #1044, and the body answers it in one sentence.

## Checks already done

- Councils (GPT 6.3 Astra, one critic per round): plan rule1044-plan rounds 1-3 (round 3's point rejected by the orchestrator as mock-only, C3.8 (d)); patch rule1044-patch rounds 1-2 blocked (netvm loop on load, dispid 0), both fixed with tests, round 3 clean; shape rule1044-shape round 1 ship on this tree; prose rule1044-prose (cut-only and reader test) on the body.
- `style-check --kind commit-msg`: 0 failures, 0 warnings on both messages. `--kind shape`: 0 failures, WARN `size` (77 changed non-test lines, reason in DECISION.md and the shape context), test ratio INFO (130 test code lines for 44 non-test).
- Unit arms (`./run-tests` on test_213, test_208, test_209 and `qubes/tests/vm/mix/net.py`): 18 passed on this tree. A `continue` -> `return` mutation of the shared-address check fails test_181. Patch round 2's and round 1's fixes, the previous version's fix and main each fail the tests they should.
- CI's commands on each commit, in the Fedora 41 test container: the same 50 failing test IDs as main (storage tests), 1072 and 1075 passed; pylint 10.00/10, mypy and black pass.
- Live on bare-metal Qubes OS 4.3.2 (dom0 without KSM): stock 4.3.53, the previous version, this version, stock again, in two jobs under the host lock. Both ended with the stock package, `rpm -V` the same as before, default_netvm unset, no test qube left and the lock released.
- `style-check --kind pr-body` on `body.md`: 0 failures. WARN S6 is the fixed one-sentence disclosure.
