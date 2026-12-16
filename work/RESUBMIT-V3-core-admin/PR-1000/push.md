# Push instructions for QubesOS/qubes-core-admin#1000

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Two commits replace the PR's one commit: the fix, then the tests commit that needs it. Each commit builds and passes the repository's tests on its own. The new body is `body.md` (written again from FACTS.md, not edited on top of the old body) and the new title is `title.txt`. Nobody asked for the change, so no reply goes with it.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1000 |
| Head branch | `fix/dispvm-persist-firewall` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | 50ef69c4f4054eda0b85b16f1230fd767728b5b7 (unchanged since 14 Dec; GitHub snapshot of 15 Dec 23:51 UTC and `git ls-remote` at 00:50 UTC) |
| Bundle | `qubes-core-admin-1000.bundle`, sha256 1904bd5d3fa3fb954d0ca6fc690c0a89ce02c9c319dd5a0ff5c6fd02589ae7bc |
| Ref in the bundle | `refs/heads/fix/dispvm-persist-firewall` = 5f7be13f6acdcc9b04e1dd36a66f0ac1d39ebfcd (unsigned) |
| Commits | ae7d01ba380dbeb875eb98bd113805d6c9e95517 (fix), then 5f7be13f6acdcc9b04e1dd36a66f0ac1d39ebfcd (tests) |
| Base | 54618967645f712a6cab3f412b29584d8a2a75d1 (upstream `main` when the reworks started); the branch merges into `main` fb2b66d8 without conflict and its test modules pass on the merged tree |
| Tree that the shape review judged | f8a23152675d8f26384a7054a3f8053ad809068f |
| Shape review | COUNCIL/RESUBMIT-V3-core-admin-PR-1000-shape/round-1 (shape, clean, GPT 6.3 Astra: ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Save firewall rules cloned from the disposable template [sec:mid]` (the priority judge's verdict of 16 Dec, PRIORITY-11318/VERDICT.md; QubesOS/qubes-issues#11318 gets the same tag) |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1000.bundle
   git fetch qubes-core-admin-1000.bundle refs/heads/fix/dispvm-persist-firewall
   git rev-parse FETCH_HEAD^{tree}        # must print f8a23152675d8f26384a7054a3f8053ad809068f
   git log --format='%an <%ae>%n%B' 54618967645f712a6cab3f412b29584d8a2a75d1..FETCH_HEAD
   ```

3. Sign both commits without changing them (`resubmit_apply.py` rebuilds each commit with `git commit-tree -S`, keeping author, date and message bytes), then check the tree again: it must still be f8a23152675d8f26384a7054a3f8053ad809068f.
4. Push once, with `--force-with-lease=fix/dispvm-persist-firewall:50ef69c4f4054eda0b85b16f1230fd767728b5b7`.
5. The proof folder `proof-for-publish/QubesOS__qubes-core-admin__1000-r3/` of this lane dir is published by the proof step, which puts the README permalink where `body.md` says PROOF_URL.
6. Set the title from `title.txt` and the body from `body.md`.

## Checks already done

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` on both commit messages: 0 failures, 0 warnings.
- `style-check --kind shape` on the branch: no failure; every warning is answered in NOTES.md.
- CI's commands (pytest under the repository's `run-tests`, pylint, mypy, black `-l80`) in the Fedora 41 test container on the base and on each commit: each commit has the base's failing test ids (storage and pool tests the container can't run) and nothing else; pylint, mypy and black are clean (`ci/` in this item's folder).
- Unit arms: the new test fails on the base with the test files added, passes on the head, fails with the fix reverted (`arms.txt`).
- `style-check --kind pr-body` on `body.md`: see `style-body.txt`.
