# Push instructions for QubesOS/qubes-core-admin#1032

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Two commits replace the PR's one commit: the fix, then the tests commit that needs it. Each commit builds and passes the repository's tests on its own. The new body is `body.md` (written again from FACTS.md, not edited on top of the old body) and the new title is `title.txt`. Nobody asked for the change, so no reply goes with it.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1032 |
| Head branch | `fix/protect-backup-restore-tags` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | 7b820853b6ca84bfd2667c3b28c3c27196770a41 (unchanged since 14 Dec; GitHub snapshot of 15 Dec 23:51 UTC and `git ls-remote` at 00:50 UTC) |
| Bundle | `qubes-core-admin-1032.bundle`, sha256 63e49630d446c50e80a010174f9408fe12c114ecebb1c5f40ef34604f3a7179e |
| Ref in the bundle | `refs/heads/fix/protect-backup-restore-tags` = e68566e901c3ba577634e6445637754be2ef1ebb (unsigned) |
| Commits | c04dd0e2abc8f3c4bf27fea45f9b3a8e40f590b7 (fix), then e68566e901c3ba577634e6445637754be2ef1ebb (tests) |
| Base | 54618967645f712a6cab3f412b29584d8a2a75d1 (upstream `main` when the reworks started); the branch merges into `main` fb2b66d8 without conflict and its test modules pass on the merged tree |
| Tree that the shape review judged | cae9b0d63e92ae0fae5527dd2afe06afd3a0707d |
| Shape review | COUNCIL/RESUBMIT-V3-core-admin-PR-1032-rework/round-3 (shape, clean, GPT 6.3 Astra: ship), after shape round 1 of COUNCIL/RESUBMIT-V3-core-admin-PR-1032-shape said shrink |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Let only dom0 change backup-restore-* tags [sec:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1032.bundle
   git fetch qubes-core-admin-1032.bundle refs/heads/fix/protect-backup-restore-tags
   git rev-parse FETCH_HEAD^{tree}        # must print cae9b0d63e92ae0fae5527dd2afe06afd3a0707d
   git log --format='%an <%ae>%n%B' 54618967645f712a6cab3f412b29584d8a2a75d1..FETCH_HEAD
   ```

3. Sign both commits without changing them (`resubmit_apply.py` rebuilds each commit with `git commit-tree -S`, keeping author, date and message bytes), then check the tree again: it must still be cae9b0d63e92ae0fae5527dd2afe06afd3a0707d.
4. Push once, with `--force-with-lease=fix/protect-backup-restore-tags:7b820853b6ca84bfd2667c3b28c3c27196770a41`.
5. The proof folder `proof-for-publish/QubesOS__qubes-core-admin__1032-r3/` of this lane dir is published by the proof step, which puts the README permalink where `body.md` says PROOF_URL.
6. Set the title from `title.txt` and the body from `body.md`.

## Checks already done

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` on both commit messages: 0 failures, 0 warnings.
- `style-check --kind shape` on the branch: no failure; every warning is answered in NOTES.md.
- CI's commands (pytest under the repository's `run-tests`, pylint, mypy, black `-l80`) in the Fedora 41 test container on the base and on each commit: each commit has the base's failing test ids (storage and pool tests the container can't run) and nothing else; pylint, mypy and black are clean (`ci/` in this item's folder).
- Unit arms: the new test fails on the base with the test files added, passes on the head, fails with the fix reverted (`arms.txt`).
- `style-check --kind pr-body` on `body.md`: see `style-body.txt`.
