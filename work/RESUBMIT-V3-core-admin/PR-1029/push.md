# Push instructions for QubesOS/qubes-core-admin#1029

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Two commits replace the PR's one commit: the fix, then the tests commit that needs it. Each commit builds and passes the repository's tests on its own. The new body is `body.md` (written again from FACTS.md, not edited on top of the old body) and the new title is `title.txt`. Nobody asked for the change, so no reply goes with it.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1029 |
| Head branch | `fix/hvm-stubdom-netvm-change` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | 639dab77fb273c6e889cbef09beca2af23e4404c (unchanged since 14 Dec; GitHub snapshot of 15 Dec 23:51 UTC and `git ls-remote` at 00:50 UTC) |
| Bundle | `qubes-core-admin-1029.bundle`, sha256 8de67a845fab8520c49f337b673a6afbb049387ba11a97363d527bed521943d8 |
| Ref in the bundle | `refs/heads/fix/hvm-stubdom-netvm-change` = 0a6ccb7c13c22f74e7b95aaed66567de2cc409fe (unsigned) |
| Commits | 2e83cc6b3c7efa3132cd6168300a1e10c6bf72b1 (fix), then 0a6ccb7c13c22f74e7b95aaed66567de2cc409fe (tests) |
| Base | 54618967645f712a6cab3f412b29584d8a2a75d1 (upstream `main` when the reworks started); the branch merges into `main` fb2b66d8 without conflict and its test modules pass on the merged tree |
| Tree that the shape review judged | 655b64f80aa12ca887177435cf811490ce41c748 |
| Shape review | COUNCIL/RESUBMIT-V3-core-admin-PR-1029-shape/round-1 (shape, clean, GPT 6.3 Astra: ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Refuse netvm change while the stubdomain has a vif [sec:mid]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since this item was written, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1029.bundle
   git fetch qubes-core-admin-1029.bundle refs/heads/fix/hvm-stubdom-netvm-change
   git rev-parse FETCH_HEAD^{tree}        # must print 655b64f80aa12ca887177435cf811490ce41c748
   git log --format='%an <%ae>%n%B' 54618967645f712a6cab3f412b29584d8a2a75d1..FETCH_HEAD
   ```

3. Sign both commits without changing them (`resubmit_apply.py` rebuilds each commit with `git commit-tree -S`, keeping author, date and message bytes), then check the tree again: it must still be 655b64f80aa12ca887177435cf811490ce41c748.
4. Push once, with `--force-with-lease=fix/hvm-stubdom-netvm-change:639dab77fb273c6e889cbef09beca2af23e4404c`.
5. The proof folder `proof-for-publish/QubesOS__qubes-core-admin__1029-r3/` of this lane dir is published by the proof step, which puts the README permalink where `body.md` says PROOF_URL.
6. Set the title from `title.txt` and the body from `body.md`.

## Checks already done

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` on both commit messages: 0 failures, 0 warnings.
- `style-check --kind shape` on the branch: no failure; every warning is answered in NOTES.md.
- CI's commands (pytest under the repository's `run-tests`, pylint, mypy, black `-l80`) in the Fedora 41 test container on the base and on each commit: each commit has the base's failing test ids (storage and pool tests the container can't run) and nothing else; pylint, mypy and black are clean (`ci/` in this item's folder).
- Unit arms: the new test fails on the base with the test files added, passes on the head, fails with the fix reverted (`arms.txt`).
- `style-check --kind pr-body` on `body.md`: see `style-body.txt`.
