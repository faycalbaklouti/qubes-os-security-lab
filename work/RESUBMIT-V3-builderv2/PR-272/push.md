# push.md: QubesOS/qubes-builderv2#272 (pr-revision)

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-builderv2). For the judge: the lane has no credentials and pushed nothing.

## What goes out

Two commits replace the PR's only commit: first the fix, then its test (user rule of 15 Dec: tests in their own commit). The code is the rework of 15 Dec, unchanged. The title stays `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`. The body is replaced by `body.md`.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-builderv2/pull/272 |
| Head branch | `fix/rpmbuildinfo-validate-filenames` in `faycalbaklouti/qubes-builderv2` |
| Head on GitHub now | `5577325734ef9b618207d218a3224f7bf8f7345b` (`git ls-remote` refs/pull/272/head, 16 Dec 02:38 UTC) |
| Bundle | `qubes-builderv2-272.bundle`, sha256 `9c7775886f57692d6cc7f3c9e7562000bfa0d79e7aa5563d0b74bb962bfeef0a` (`bundle-verify.txt`) |
| Ref in the bundle | `refs/heads/fix/rpmbuildinfo-validate-filenames` = `372000e2b6f85f088c3dc592c4c9d7b02d8ffa82` (unsigned) |
| Parent | `12fc331b832e7384ceeba902a2af6978464857cc` (the PR's base; upstream `main` is `da52b9d`, which changes only `example-configs/qubes-os-main.yml`) |
| Commit 1 | `2230c943` `sign_rpm: validate filenames in update-rpmbuildinfo`, tree `8b79ced57ded822fe9141a86f5ebbce4af0dbd69` |
| Commit 2 | `372000e2` `tests: check file names in update-rpmbuildinfo`, tree `02489d356a5b8b83d60e70a7b597a241e9e5987c` (the shape-reviewed tree) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> on both; no trailers |

## Why this goes out under the stop on non-security submissions

The PR is ours and already open, and the user asked on 16 Dec to bring every submitted item to the current standard with no pacing. The current head must not stay mergeable as it is. It makes a listed but missing package fatal, so the sign stage fails for real builds such as dummy-psu 1.0.1-4 (proof `sign-cases/qb-prhead-dpsu.log`: rc=1). 25 of the 1,740 published R4.3 buildinfo files list such a package.

## Steps

1. Read the PR again: body, comments, reviews, head. If a person has commented or reviewed since 16 Dec 02:38 UTC, or the head is no longer `5577325`, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-builderv2` that has `12fc331`:

   ```
   git bundle verify qubes-builderv2-272.bundle
   git fetch qubes-builderv2-272.bundle refs/heads/fix/rpmbuildinfo-validate-filenames
   git checkout -B fix/rpmbuildinfo-validate-filenames FETCH_HEAD
   git rev-parse HEAD^{tree} HEAD~1^{tree}   # 02489d356a5b8b83d60e70a7b597a241e9e5987c, then 8b79ced57ded822fe9141a86f5ebbce4af0dbd69
   git log --format='%an <%ae>%n%cn <%ce>%n%B' 12fc331..HEAD
   ```

3. Sign both commits without changing them (key C639016166787AC6), for example `git rebase --exec 'git commit --amend --no-edit -S' 12fc331b832e7384ceeba902a2af6978464857cc`. Then check both trees again (step 2) and `git log --show-signature 12fc331..HEAD`.
4. Push once:

   ```
   git push --force-with-lease=fix/rpmbuildinfo-validate-filenames:5577325734ef9b618207d218a3224f7bf8f7345b origin HEAD:fix/rpmbuildinfo-validate-filenames
   ```

5. Publish `proof-for-publish/QubesOS__qubes-builderv2__272-r2/` and put its README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d60bdfcd069db8ae4177929e0381cfe784ff28a/proofs/QubesOS__qubes-builderv2__272-r2/README.md. The folder has no lab host names, addresses or lane IDs (grep in this lane's notes).
6. Replace the PR body with `body.md` once, in place. No reply goes with it: nobody but Codecov has commented.

## Checks already done on this branch

- `style-check --kind shape --git <checkout> --base 12fc331`: 0 failures, 0 warnings, tree `02489d35`, 10 changed non-test lines (`style-shape.txt`).
- `style-check --kind commit-msg --repo QubesOS/qubes-builderv2`: commit 1 has 0 failures and 1 warning, commit 2 has 0 failures and 0 warnings (`style-commit-msg-1.txt`, `-2.txt`). The warning says `sign_rpm:` isn't among the most common prefixes. The history uses plugin names as prefixes (`source_rpm:` 20 times, `publish_rpm:` 7, `chroot_rpm:` 3), and the PR already carries this subject.
- Per-commit tests and lint, as CI runs them: `DECISION.md`, "Per-commit checks", and the proof page.
- Council: `COUNCIL/RESUBMIT-V3-builderv2-PR-272-plan/round-1` (plan, answered), `COUNCIL/RESUBMIT-V3-builderv2-PR-272-shape/round-1` (shape, clean, ship, `TREE.txt` = `02489d35`) and `COUNCIL/RESUBMIT-V3-builderv2-PR-272-prose/` (the body).
