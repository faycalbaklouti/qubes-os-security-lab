# Push instructions for freedomofpress/securedrop-workstation#2071

Written 15 Dec 2026 by Claude Opus 5.5 (lane REV-2071-DEEPLOW; Fable 5.2 was unavailable, see family.note). For the judge; the lane has no credentials and pushed nothing.

**Held, not queued.** The shape round on this tree (council REV-2071-DEEPLOW round 4, one critic, GPT 6.3 Astra) says "shrink": drop the "USB drive unmounted" line and its commit paragraph. council.py stops councils at round 4, so the orchestrator decides: keep the line (the lane's recommendation, reasons in round-4/RESPONSES.md) and queue this item as it is, or drop it, which needs a new tree, a short re-proof and a new shape round. Don't push before that decision.

## What goes out

One commit that replaces the PR's only commit, answering deeplow's review (6357887766): the path from vault's folder dialog is decoded as ASCII and a non-ASCII path or one with control characters ends the export with deeplow's two errors; the UTF-8 decoding is gone; the check on the unquoted path and the unmount message stay; two tests in tests/test_submission_key.py; a new commit message with a plain subject.

| | |
|---|---|
| PR | https://github.com/freedomofpress/securedrop-workstation/pull/2071 |
| Head branch | `fix/usb-mount-path-with-spaces` in `faycalbaklouti/securedrop-workstation` |
| Head on GitHub now | 9f77268572f429ade6700db11b90accdf7d8682e (API read 15 Dec 21:31 UTC; snapshot of 20:39 UTC agrees) |
| Bundle | `securedrop-workstation-2071-revision.bundle`, sha256 55a306fccc150643312bbc74a22a93f14e4f534daf7134266a4c0bc7b86e35fc |
| Ref in the bundle | `refs/heads/rev2071/2071` = 7f2ef29d88fc2235bae202196a97b55f80d5f0c2 (unsigned) |
| Parent | b7f8edbd553f5f133546ec22c94fc290dfacb87e (the PR's base; upstream `main` is now c114b659, which changed only securedrop_manage/main.py, so no rebase) |
| Tree of the shape round | a5cf1f564d0ad6edf29944f74209f4f3981983dc |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no Signed-off-by (the repository's commits carry none) and no Co-authored-by |
| New title | `Accept USB paths with spaces in submission key export [bug:low]` (was `copy_pub_key_to_usb: check /media/ before shlex.quote [bug:low]`) |
| Body | `body.md` (replaces the whole body; https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2354e66956ce9fe7770f576b1ccb7ade4e7b1967/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md goes to the proof README permalink) |
| Reply | `reply.md`, in deeplow's thread: in_reply_to 4934868978 (the root; 4935089453 is his follow-up there), after the push and the body edit |
| `git diff --shortstat` against b7f8edbd | PR head 9f77268: 1 file, +6/-4; revision: 2 files, +51/-4 (production 13/4, tests 38) |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has commented or reviewed since deeplow's review of 15 Dec 19:01:38 UTC (nothing newer at 21:31 UTC), stop and follow their word.
2. In a clone of `faycalbaklouti/securedrop-workstation` that has b7f8edbd:

   ```
   git bundle verify securedrop-workstation-2071-revision.bundle
   git fetch securedrop-workstation-2071-revision.bundle refs/heads/rev2071/2071
   git checkout -B fix/usb-mount-path-with-spaces FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print a5cf1f564d0ad6edf29944f74209f4f3981983dc
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. If commits for this repository are signed, sign without changing it (`git commit --amend --no-edit -S`) and check the tree again.
4. Push once:

   ```
   git push --force-with-lease=fix/usb-mount-path-with-spaces:9f77268572f429ade6700db11b90accdf7d8682e origin HEAD:fix/usb-mount-path-with-spaces
   ```

5. Publish `proof-for-publish/freedomofpress__securedrop-workstation__2071-revision/` (README by Claude Opus 5.5) and put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2354e66956ce9fe7770f576b1ccb7ade4e7b1967/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md.
6. Set the new title and replace the body with body.md.
7. Post reply.md as the answer to review comment 4934868978.

## Checks already done on this tree

- `style-check --kind commit-msg --repo freedomofpress/securedrop-workstation`: 0 failures, 0 warnings.
- `style-check --kind shape --base b7f8edbd --last-review 2026-12-15T19:01:38Z`: 0 failures, 2 warnings (`same-stmt` on deeplow's two `raise SubmissionKeyException(...)` lines: two errors for two failures).
- CI's own commands in quay.io/fedora/fedora:41: `make lint` exit 0; `make test-local` 293 passed, 238 skipped (`main`: 290 passed, 238 skipped).
- Three arms of the new tests (proof `unit-tests/three-arms.log`): pass on this tree; all three fail with the script reverted to `main` and on current `main`; the two refusal cases fail on the earlier head 9f77268.
- Live on bare-metal Qubes OS 4.3.2 with the installed RPMs of `main`, 9f77268 and this tree, through vault's real folder dialog (proof README and `live.log`).
- Council: see the item's council record.
