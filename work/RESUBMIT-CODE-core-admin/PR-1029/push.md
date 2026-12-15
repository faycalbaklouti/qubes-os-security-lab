# Push instructions for QubesOS/qubes-core-admin#1029

Written 14 Dec 2026 by Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit: the new check lives in a method of its own and the existing check stays where it is, the `default_netvm` handler builds its list of qubes once, two tests in the existing classes replace 127 test lines, and the commit message is new (no prefix, a bare issue line). The live run used the package built from this commit before its last change (one line of a unit test, one sentence of the message); the two files outside the tests are the same git blobs in both (`checks/tested-tree-vs-final.txt` in the proof folder).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1029 |
| Head branch | `fix/hvm-stubdom-netvm-change` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | 639dab77fb273c6e889cbef09beca2af23e4404c (read 14 Dec 21:08 UTC) |
| Bundle | `qubes-core-admin-1029.bundle`, sha256 f0a3458998f5dfac8712760d0624f4defbb6c30037e7fd6250f3f07709dc1467 |
| Ref in the bundle | `refs/heads/rcca/1029` = bb91b99fe13b995c6ddff41e3ebbc2a924550fec (unsigned) |
| Parent | 54618967645f712a6cab3f412b29584d8a2a75d1 (upstream `main` when the lane started; `main` is now a9419362, and the commit merges into it without conflict) |
| Tree that the shape review judged | 655b64f80aa12ca887177435cf811490ce41c748 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Refuse netvm change while the stubdomain has a vif [sec:mid]` |

The maintainers labelled QubesOS/qubes-issues#6829 `security`, so the kind stays `sec`.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since 21:08 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1029.bundle
   git fetch qubes-core-admin-1029.bundle refs/heads/rcca/1029
   git checkout -B fix/hvm-stubdom-netvm-change FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 655b64f80aa12ca887177435cf811490ce41c748
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be 655b64f80aa12ca887177435cf811490ce41c748.
4. Push once:

   ```
   git push --force-with-lease=fix/hvm-stubdom-netvm-change:639dab77fb273c6e889cbef09beca2af23e4404c origin HEAD:fix/hvm-stubdom-netvm-change
   ```

5. Publish the proof folder `proof-for-publish/QubesOS__qubes-core-admin__1029-r2/` from the lane dir and put the permalink of its README where `FACTS.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/README.md`. The folder is already sanitized (see its last paragraph); the raw logs are in `PR-1029/live-raw/`.
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md` (written again from the fact list, not edited on top of the old body). No reply is owed to anyone.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 2 warnings, 2 warnings (`size`: 31 of the 54 changed non-test lines are the existing loop body of `on_property_pre_set_default_netvm()` re-indented, `git diff -w` shows 9 added and 2 removed lines in `qubes/app.py`; `prod-copy`: the re-indented `fire_event` call, which is on `main` in both places already) (`style-shape.txt`).
- `style-check --kind issue` on the proof README: 0 failures; its warnings are about sentences that name the commit, the package and the repository, and about the fixed-form models line.
- Council: the last round, a shape round on this tree, is clean (`COUNCIL/RESUBMIT-CODE-core-admin-1029/`, shape round 4).
- The commit merges into `main` a9419362 without conflict and its test modules pass on the merged tree (`merge-check/`). It is not rebased.
