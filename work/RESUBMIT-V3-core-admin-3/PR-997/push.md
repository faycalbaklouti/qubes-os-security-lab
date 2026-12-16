# Push instructions for QubesOS/qubes-core-admin#997

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). For the judge; the lane has no credentials and pushed nothing.

## What goes out

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/997 |
| Head branch | `fix/security-hardening` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub when read | `6a5c0d0a9a247e40810b5b4cd419fe9123070edd` (GitHub snapshot of 16 Dec 03:03 UTC and `git ls-remote` at 03:47 UTC) |
| Bundle | `qubes-core-admin-997.bundle`, sha256 `20699207517dbaf88a85ec7211416833bd02bea16f4b6c7071b4fa1cb109fd81` |
| Ref in the bundle | `refs/heads/fix/security-hardening` = `e3e4525e63e356080076935cefb91430841bc36e` (unsigned) |
| Base | `a9419362d5b9acfb72f855c8037f8d7323180505` (upstream main); the branch merges into main `fb2b66d8` without conflict |
| Tree that the shape review judged | `0a3e698ab6af4112d8b9b214e3daf44ae83248a9` |
| Shape review | `COUNCIL/RESUBMIT-V3-core-admin-3-PR-997-shape/round-1` (clean, ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | unchanged: `Deny qubes.ConnectUDP by default like qubes.ConnectTCP [feat:mid]` |

| # | Commit | Subject |
|---|---|---|
| 1 | `e3e4525e63e356080076935cefb91430841bc36e` | Deny qubes.ConnectUDP by default like qubes.ConnectTCP |

The branch name `fix/security-hardening` is the PR's existing head branch.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-997.bundle
   git fetch qubes-core-admin-997.bundle refs/heads/fix/security-hardening
   git rev-parse FETCH_HEAD^{tree}        # must print 0a3e698ab6af4112d8b9b214e3daf44ae83248a9
   git log --format='%an <%ae>%n%B' a9419362d5b9acfb72f855c8037f8d7323180505..FETCH_HEAD
   ```

3. Sign the commits without changing them (keep author, dates and message bytes), then check the tree again: it must still be `0a3e698ab6af4112d8b9b214e3daf44ae83248a9`.
4. Push once, with `--force-with-lease=fix/security-hardening:6a5c0d0a9a247e40810b5b4cd419fe9123070edd`.
5. Publish the proof folder named in the item's `proof`, which puts the README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c9a3f1ed1127ab89604d22824c1b0183e16c36bd/proofs/QubesOS__qubes-core-admin__997-commits/README.md.
6. Set the body from `body.md`; the title stays as it is. No comment goes with the push.

## Checks already done

- The commit is the earlier rework's `e3e4525e` (lane RESUBMIT-CODE-core-admin-w2a, Claude Fable 5.2), which the live run and the parser run of 14 Dec tested; it replaces the PR's head `6a5c0d0a`, written by GPT 6.2 Astra.
- `style-check --kind commit-msg`: 0 failures, 0 warnings. `--kind shape`: 0 failures, 0 warnings.
- CI's commands on main `a9419362` and on the commit: the same 50 failing test IDs (storage tests); pylint, mypy and black clean.
- Before pushing, check that QubesOS/qubes-core-agent-linux#703 is still open and still names the service `qubes.ConnectUDP` (head `47c7d183` on 16 Dec).
- `style-check --kind pr-body` on `body.md`: 0 failures, 1 WARN (`T1 framing_opener`, answered in NOTES.md).
