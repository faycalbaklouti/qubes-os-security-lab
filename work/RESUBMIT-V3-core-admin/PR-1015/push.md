# Push instructions for QubesOS/qubes-core-admin#1015

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Two commits replace the PR's one commit: the fix, then the tests commit that needs it. Each commit builds and passes the repository's tests on its own. The new body is `body.md` (written again from FACTS.md, not edited on top of the old body) and the new title is `title.txt`. Nobody asked for the change, so no reply goes with it.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1015 |
| Head branch | `fix/preload-dispvm-refresh-firewall-tags` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | cf724bf8ea182be208de3eee8b24445757da0271 (unchanged since 14 Dec; GitHub snapshot of 15 Dec 23:51 UTC and `git ls-remote` at 00:50 UTC) |
| Bundle | `qubes-core-admin-1015.bundle`, sha256 069fc93cfafeb2c57196eba8e674267c47d83fd1dae306a677633b8f73be7ddb |
| Ref in the bundle | `refs/heads/fix/preload-dispvm-refresh-firewall-tags` = c4620d81f0b7f76d543176d015649e0e915c2d79 (unsigned) |
| Commits | 63bc72b518077273e621de059365f593c5ed48ff (fix), then c4620d81f0b7f76d543176d015649e0e915c2d79 (tests) |
| Base | 54618967645f712a6cab3f412b29584d8a2a75d1 (upstream `main` when the reworks started); the branch merges into `main` fb2b66d8 without conflict and its test modules pass on the merged tree |
| Tree that the shape review judged | e5f5982c9f76e4bcc771abc1b3c15f988cb38728 |
| Shape review | COUNCIL/RESUBMIT-V3-core-admin-PR-1015-shape/round-1 (shape, clean, GPT 6.3 Astra: ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Discard preloaded disposables with outdated firewall rules [sec:mid]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1015.bundle
   git fetch qubes-core-admin-1015.bundle refs/heads/fix/preload-dispvm-refresh-firewall-tags
   git rev-parse FETCH_HEAD^{tree}        # must print e5f5982c9f76e4bcc771abc1b3c15f988cb38728
   git log --format='%an <%ae>%n%B' 54618967645f712a6cab3f412b29584d8a2a75d1..FETCH_HEAD
   ```

3. Sign both commits without changing them (`resubmit_apply.py` rebuilds each commit with `git commit-tree -S`, keeping author, date and message bytes), then check the tree again: it must still be e5f5982c9f76e4bcc771abc1b3c15f988cb38728.
4. Push once, with `--force-with-lease=fix/preload-dispvm-refresh-firewall-tags:cf724bf8ea182be208de3eee8b24445757da0271`.
5. The proof folder `proof-for-publish/QubesOS__qubes-core-admin__1015-r2/` of this lane dir is published by the proof step, which puts the README permalink where `body.md` says PROOF_URL.
6. Set the title from `title.txt` and the body from `body.md`.

## Checks already done

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` on both commit messages: 0 failures, 0 warnings.
- `style-check --kind shape` on the branch: no failure; every warning is answered in NOTES.md.
- CI's commands (pytest under the repository's `run-tests`, pylint, mypy, black `-l80`) in the Fedora 41 test container on the base and on each commit: each commit has the base's failing test ids (storage and pool tests the container can't run) and nothing else; pylint, mypy and black are clean (`ci/` in this item's folder).
- Unit arms: the new test fails on the base with the test files added, passes on the head, fails with the fix reverted (`arms.txt`).
- `style-check --kind pr-body` on `body.md`: see `style-body.txt`.
