# Push instructions for QubesOS/qubes-core-admin#1036

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Three commits replace the PR's one commit: a test fixture commit that passes on `main`, the fix, then the tests commit that needs it. Each commit builds and passes the repository's tests on its own. The new body is `body.md` (written again from FACTS.md, not edited on top of the old body) and the new title is `title.txt`. Nobody asked for the change, so no reply goes with it.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1036 |
| Head branch | `fix/firewall-expire-on-resume` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | d3b9831115ef7250acb06b605d02b08b7bd5ad29 (unchanged since 14 Dec; GitHub snapshots of 15 Dec 23:51 UTC and 16 Dec 03:03 UTC, and `git ls-remote` at 03:4x UTC) |
| Bundle | `qubes-core-admin-1036.bundle`, sha256 d92060a3e655d9e0f23a1ee2c56eb401252101bbb1e83bc98e38f720c77a1201 |
| Ref in the bundle | `refs/heads/fix/firewall-expire-on-resume` = 2a29fa62d835c3d3dcd7d2ece3ee6c5b496955b6 (unsigned) |
| Commits | 9a518573802dd964bccea75b1f4ca0d3c50fa1b8 (test fixture), 534bc99e258d46e2394b6e930ce946592d9afcf8 (fix), 2a29fa62d835c3d3dcd7d2ece3ee6c5b496955b6 (tests) |
| Base | e4f81ba169bc5cd467c26ab9cf7f2970497a07af, the parent of the PR's current head; the branch merges into `main` fb2b66d8 without conflict |
| Tree that the shape review judged | 4207ceb7078d32d28ce309b858093929ac2214e8 |
| Shape review | COUNCIL/RESUBMIT-V3-core-admin-PR-1036-rework/round-3 (shape, clean, GPT 6.3 Astra: ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Drop expired firewall rules on resume [sec:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1036.bundle
   git fetch qubes-core-admin-1036.bundle refs/heads/fix/firewall-expire-on-resume
   git rev-parse FETCH_HEAD^{tree}        # must print 4207ceb7078d32d28ce309b858093929ac2214e8
   git log --format='%an <%ae>%n%B' e4f81ba169bc5cd467c26ab9cf7f2970497a07af..FETCH_HEAD
   ```

3. Sign the three commits without changing them (`resubmit_apply.py` rebuilds each commit with `git commit-tree -S`, keeping author, date and message bytes), then check the tree again: it must still be 4207ceb7078d32d28ce309b858093929ac2214e8.
4. Push once, with `--force-with-lease=fix/firewall-expire-on-resume:d3b9831115ef7250acb06b605d02b08b7bd5ad29`.
5. The proof folder `proof-for-publish/QubesOS__qubes-core-admin__1036-r3/` of this lane dir is published by the proof step, which puts the README permalink where `body.md` says PROOF_URL.
6. Set the title from `title.txt` and the body from `body.md`.

## Checks already done

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` on the three commit messages: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape` on the branch: 0 failures, 0 warnings (`style-shape.txt`).
- CI's commands (pytest under the repository's `run-tests`, pylint, mypy, black `-l80`) in the Fedora 41 test container on the base and on each commit: each commit has the base's failing test ids (storage and pool tests the container can't run) and nothing else; pylint, mypy and black are clean (`ci.md`).
- Unit arms: the new test fails on the base with the test files added, passes on the head, fails with the fix reverted (`arms.txt`).
- Live run of this tree, 16 Dec: stock, patched, stock again, each with an S3 sleep (proof folder above).
- `style-check --kind pr-body` on `body.md`: see `style-body.txt`.
