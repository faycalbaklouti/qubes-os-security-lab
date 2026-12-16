# Push instructions for QubesOS/qubes-core-admin#999

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/999 |
| Head branch | `fix/firewall-expire-reload` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `31f2251218f70cd5e64e65e17a3a05890d726e6f` (GitHub snapshot of 16 Dec 03:03 UTC and `git ls-remote` at 03:47 UTC) |
| Bundle | `qubes-core-admin-999.bundle`, sha256 `a46477907f9bc06629cdb44f55606707d07981df0fc05125f8b30b5b56964513` |
| Ref in the bundle | `refs/heads/fix/firewall-expire-reload` = `645f383501abfaf67d0855b2642dcc5b53ce34cc` (unsigned) |
| Base | `54618967645f712a6cab3f412b29584d8a2a75d1` (upstream main); the branch merges into main `fb2b66d8` without conflict |
| Tree that the shape review judged | `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-3-PR-999-shape/round-1` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | unchanged: `firewall: schedule rule expiry on load and clone [sec:mid]` |

| # | Commit | Subject |
|---|---|---|
| 1 | `d888a220f0d81fe4fd6c164f149b7076667b3458` | tests: run the expiry timer in test_006_auto_expire_rules |
| 2 | `eb0875cbe52018524c4f2802f510aadb2724289f` | firewall: schedule rule expiry on load and clone |
| 3 | `645f383501abfaf67d0855b2642dcc5b53ce34cc` | tests: check rule expiry after load and clone |

The branch conflicts with QubesOS/qubes-core-admin#1042 in `qubes/tests/vm/mix/net.py` (both add a test after `test_180_shutdown`); whichever is merged second needs a rebase.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-999.bundle
   git fetch qubes-core-admin-999.bundle refs/heads/fix/firewall-expire-reload
   git rev-parse FETCH_HEAD^{tree}        # must print 66e8a93b8dc23cb6823d4fa5112b6f765243a8ed
   git log --format='%an <%ae>%n%B' 54618967645f712a6cab3f412b29584d8a2a75d1..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed`.
4. Push once, with `--force-with-lease=fix/firewall-expire-reload:31f2251218f70cd5e64e65e17a3a05890d726e6f`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ee0dcf5e7ac9bb3146f0d066eb93fb617b936090/proofs/QubesOS__qubes-core-admin__999-commits/README.md.
6. Set the body from `body.md`; the title stays as it is. No comment goes with the push.

## Checks already done

- The final tree is the tree of the PR's current head `31f22512`; only the commits change (one becomes three).
- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` on the three messages: 0 failures; one WARN (`prefix`) on the fix commit, answered in NOTES.md (11 subjects in the history of `qubes/firewall.py` start with `firewall:`, 8 of them by marmarek).
- `style-check --kind shape`: 0 failures; WARN `size` and `old-tests`, answered in NOTES.md.
- CI's commands (pytest through `run-tests`, pylint, mypy, black `-l80`) on main and on each commit in the Fedora 41 test container: the same 50 failing test IDs (storage tests the container can't run) everywhere; pylint, mypy and black clean.
- Unit arms in the two touched test modules: 5 failed with main's code, 70 passed on the final tree, the same 5 failed with the fix commit reverted.
- `style-check --kind pr-body --sec` on `body.md`: 0 failures, 0 warnings (`style-body.txt`).
