# push.md: QubesOS/qubes-builderv2#272 (pr-revision)

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-builderv2, session 3, after the authorship hold). The lane has no credentials and pushed nothing.

## What goes out

Two commits replace the PR's only commit: the fix, then its test. This lane wrote both in this session (the earlier rework's author couldn't be shown). The behaviour is the same as the version queued before. The title stays `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`. The body is replaced by `body.md`.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-builderv2/pull/272 |
| Head branch | `fix/rpmbuildinfo-validate-filenames` in `faycalbaklouti/qubes-builderv2` |
| Head on GitHub now | `5577325734ef9b618207d218a3224f7bf8f7345b` (`git ls-remote` refs/pull/272/head, 16 Dec about 06:35 UTC) |
| Bundle | `qubes-builderv2-272.bundle`, sha256 `0868df869fe2d9ad1a2c51656b9ca91a078ec72cde53033efbd6ac7c7dbac16d` (`bundle-verify.txt`) |
| Ref in the bundle | `refs/heads/fix/rpmbuildinfo-validate-filenames` = `d42d8d67434b1986f9fa7f048e1df488c3d4f0dd` (unsigned) |
| Parent | `12fc331b832e7384ceeba902a2af6978464857cc` (the PR's base; upstream `main` is `da52b9d`, which changes only `example-configs/qubes-os-main.yml`) |
| Commit 1 | `d098de50` `sign_rpm: validate filenames in update-rpmbuildinfo`, tree `0d70c65f3176b96fb6eedd6fd45fa7f10cf31ecb` |
| Commit 2 | `d42d8d67` `tests: check file names in update-rpmbuildinfo`, tree `c5e6555f60a97863358151eceb3f7c0728ce946e` (the tree of shape round 2, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> on both; no trailers |

## Why this goes out under the stop on non-security submissions

The PR is ours and already open, and the user asked on 16 Dec to bring every submitted item to the current standard with no pacing. The current head must not stay mergeable as it is. It makes a listed but missing package fatal, so the sign stage fails for real builds such as dummy-psu 1.0.1-4 (proof `logs/2026-12-16/phase2-sign.log`: `[prhead] qb package sign rc=1 listed=6 signed=0`). 25 of the 1,740 published R4.3 buildinfo files list such a package.

## Steps

1. Read the PR again: body, comments, reviews, head. If a person has commented or reviewed since 16 Dec 06:35 UTC, or the head is no longer `5577325`, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-builderv2` that has `12fc331`:

   ```
   git bundle verify qubes-builderv2-272.bundle
   git fetch qubes-builderv2-272.bundle refs/heads/fix/rpmbuildinfo-validate-filenames
   git checkout -B fix/rpmbuildinfo-validate-filenames FETCH_HEAD
   git rev-parse HEAD^{tree} HEAD~1^{tree}   # c5e6555f60a97863358151eceb3f7c0728ce946e, then 0d70c65f3176b96fb6eedd6fd45fa7f10cf31ecb
   git log --format='%an <%ae>%n%cn <%ce>%n%B' 12fc331..HEAD
   ```

3. Sign both commits without changing them (key C639016166787AC6), for example `git rebase --exec 'git commit --amend --no-edit -S' 12fc331b832e7384ceeba902a2af6978464857cc`. Then check both trees again (step 2) and `git log --show-signature 12fc331..HEAD`.
4. Push once: `git push --force-with-lease=fix/rpmbuildinfo-validate-filenames:5577325734ef9b618207d218a3224f7bf8f7345b origin fix/rpmbuildinfo-validate-filenames`.
5. Publish `proof-for-publish/QubesOS__qubes-builderv2__272-r3/` and put its README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-builderv2__272-r3/README.md. The folder has no lab host names, addresses or lane IDs (checked by grep).
6. Replace the PR body with `body.md`. The title doesn't change. No reply goes with it: nobody but Codecov commented.
