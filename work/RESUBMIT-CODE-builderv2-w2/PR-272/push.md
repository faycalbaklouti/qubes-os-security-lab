# push.md: QubesOS/qubes-builderv2#272 (pr-revision)

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-builderv2-w2). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit. The check moves from a second loop before signing into one test of the names the script already extracts, it refuses only names containing `/`, and a test in `tests/test_scripts.py` comes with it. The title stays.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-builderv2/pull/272 |
| Head branch | `fix/rpmbuildinfo-validate-filenames` in `faycalbaklouti/qubes-builderv2` |
| Head on GitHub now | `5577325734ef9b618207d218a3224f7bf8f7345b` (`git ls-remote` refs/pull/272/head, 15 Dec 15:20 UTC) |
| Bundle | `qubes-builderv2-272.bundle`, sha256 `e8a36836bfc8dc422c3979b3f91a3cbb834e3e4e90daa7c4d5a015387c4ce6ff` (`bundle-verify.txt`) |
| Ref in the bundle | `refs/heads/fix/rpmbuildinfo-validate-filenames` = `28019da4ef7b99f18411984159e0cfbb6b34e377` (unsigned) |
| Parent | `12fc331b832e7384ceeba902a2af6978464857cc` (upstream `main`, unchanged at 15:20 UTC) |
| Tree | `9079e1757f6e11135fc1fabf412be7caee7b5874` (the tree of the shape round, `COUNCIL/RESUBMIT-CODE-builderv2-w2-272/round-<last>/TREE.txt`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no trailers |
| Title | `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]` (unchanged) |

## Why this goes out even under the stop on non-security submissions

The PR is ours and already open, and it is not a security item (`[bug:low]`, confirmed by the kind sweep of 14 Dec and its cross-family check). The user asked on 14 Dec to apply the new rules to existing submissions; the stop on new non-security submissions is the judge's call. But the PR's current head must not stay mergeable as it is: merging `5577325` makes the sign stage fail for real builds that list a package copy-out skipped (dummy-psu 1.0.1-4 for host-fc41: rc=1, proof `sign-cases/qb-prhead-dpsu.log`; 16 published R4.3 builds of 5 packages have such lists). So the judge should either push this revision or close the PR; leaving `5577325` open is the one option that can break official builds.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has commented or reviewed since 15 Dec 15:20 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-builderv2` that has upstream `main`:

   ```
   git bundle verify qubes-builderv2-272.bundle
   git fetch qubes-builderv2-272.bundle refs/heads/fix/rpmbuildinfo-validate-filenames
   git checkout -B fix/rpmbuildinfo-validate-filenames FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 9079e1757f6e11135fc1fabf412be7caee7b5874
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be `9079e1757f6e11135fc1fabf412be7caee7b5874`.
4. Push once:

   ```
   git push --force-with-lease=fix/rpmbuildinfo-validate-filenames:5577325734ef9b618207d218a3224f7bf8f7345b origin HEAD:fix/rpmbuildinfo-validate-filenames
   ```

5. Publish `proof-for-publish/QubesOS__qubes-builderv2__272-r2/` and put its README permalink where `FACTS.md` says PROOF_URL. The folder has no lab host names or addresses (checked with a grep for host names, private addresses and lane IDs).
6. Have the prose step write the body again from `FACTS.md` (regenerate, don't append), run D6 and `style-check --kind pr-body --repo QubesOS/qubes-builderv2 --title "sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]"` on it, and edit the body in place once. No reply is owed: nobody but Codecov commented.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-builderv2`: 0 failures, 1 warning (`style-commit-msg.txt`). The warning says `sign_rpm:` isn't among the repository's most common prefixes; the repository uses plugin names as prefixes (`publish_rpm:`, `publish_deb:`, `source_deb:`), and the PR already carries this subject.
- `style-check --kind shape`: 0 failures, 0 warnings, 8 changed non-test lines (`style-shape.txt`).
- Tests and CI checks on main and on this commit (proof README, "Tests and CI checks"): the new test fails on main, passes with the fix, fails with the script reverted; `./run-tests.sh tests/test_scripts.py` 20 passed on main and 21 here; CI's `pytest` targets show the same 10 executor failures on both (they need Docker or a Qubes disposable); black, shellcheck and mypy output identical on both.
- End to end with `qb package sign` and `publish` in the qubesos-ci container: proof README.
- Council: `COUNCIL/RESUBMIT-CODE-builderv2-w2-272/`, plan round 1, patch round 2 and the shape round on this tree (results in the queue item).
