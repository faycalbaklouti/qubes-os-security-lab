# Push instructions for QubesOS/qubes-app-linux-split-ssh#3

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-app-linux-split-ssh-w2). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit. In both loops that read a key's option file (`src/start-agent` and `load_from_dir()` in `src/split-ssh`), `[ -L FILE ] || [ -e FILE ]` replaces `[ -r FILE ]`, so the existing `cat` reads the file and a file that exists but can't be read stops the script with an error. Two integration tests in `TC_00_Direct`. The old head's `cat ... 2>/dev/null || true`, which hid every read error, is gone. `git diff --shortstat` against `main`: old head `1 file changed, 3 insertions(+), 4 deletions(-)`, new head `3 files changed, 51 insertions(+), 2 deletions(-)` (2 changed lines outside the tests).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3 |
| Head branch | `selinux-option-files` in `faycalbaklouti/qubes-app-linux-split-ssh` |
| Head on GitHub now | `b17a6d9a2db27edecdd5b4801ae63ccee47fce07` (`git ls-remote`, 15 Dec 14:14 UTC) |
| Bundle | `qubes-app-linux-split-ssh-3.bundle`, sha256 `37404c07c7370a5be0d2e0584ee6bf9824ff18426fbbe4aa73baaf71c52edcc7` (complete history) |
| Ref in the bundle | `refs/heads/selinux-option-files` = `527089fbc5401913ca6f7ec429211ee409aa9643` (unsigned) |
| Parent | `b7082e9c22cffe763833c6125bdcd1c89332e749` (upstream `main` and `main-staging`, unchanged at 14:14 UTC; not rebased) |
| Tree that the shape review judged | `d63c4ac43b5819fc7edd206a95107795f7b1de2e` |
| Author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| New title | `Read .ssh-add-option whenever the file exists [sec:mid]` |
| Reply | `reply.txt`, one top-level comment after the push |

The kind stays `sec`, as SEC-KIND-XFAM confirmed for this PR and for QubesOS/qubes-issues#11396. Its two retitle items (`SEC-KIND-XFAM-QubesOS-qubes-app-linux-split-ssh-3`, `SEC-KIND-XFAM-QubesOS-qubes-issues-11396`) are held because the old proof page says "Not a qube-isolation break". The new proof page (`proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r2/`) states the security grounds instead. This item sets the PR title itself; the issue's retitle can go out with it once its body insert points at the new proof page instead of `9b40a2fe`.

## Steps

1. Read the PR again (body, comments, reviews, head). If anyone has commented or reviewed since DemiMarie's comment of 14 Dec 17:23 UTC, stop and follow the latest word. Check that the head is still `b17a6d9a`.
2. In a clone of `faycalbaklouti/qubes-app-linux-split-ssh` that has upstream `main`:

   ```
   git bundle verify qubes-app-linux-split-ssh-3.bundle
   git fetch qubes-app-linux-split-ssh-3.bundle refs/heads/selinux-option-files
   git checkout -B selinux-option-files FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print d63c4ac43b5819fc7edd206a95107795f7b1de2e
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be `d63c4ac43b5819fc7edd206a95107795f7b1de2e`.
4. Push once:

   ```
   git push --force-with-lease=selinux-option-files:b17a6d9a2db27edecdd5b4801ae63ccee47fce07 origin HEAD:selinux-option-files
   ```

5. Publish the proof folder `proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r2/` and put the permalink of its README where `FACTS.md` and the body say `PROOF_URL`.
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md` (written from the fact list, not edited on top of the old body). The body uses `Related to QubesOS/qubes-issues#11396`, not `Fixes`: the labeling half stays open.
7. Post `reply.txt` as one top-level comment on the PR (DemiMarie's comment is a top-level comment, not a review thread).

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-app-linux-split-ssh`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 0 warnings; 4 changed non-test lines, 36 test code lines (`style-shape.txt`).
- `style-check --kind reply` on `reply.txt`: 0 failures, 0 warnings.
- Lint as the repository guide lists it, on this tree: shellcheck has the same single SC2015 info note as `main`, black clean (`lint.txt`).
- Council `RESUBMIT-CODE-app-linux-split-ssh-w2-3`: plan round 1, patch rounds 2 and 3 (3 clean), shape round 4 clean on this tree with `ship` from GPT 6.3 Astra and Gemini 4 Neon (`TREE_HASH` in the round folder). Reply council `RESUBMIT-CODE-app-linux-split-ssh-w2-3-reply`: see SUMMARY.md for its last round.
- Lab: the repository's tests through `qubes.tests.run` on Fedora 44 (enforcing) and Debian 13, shipped 1.1.0, this PR, shipped 1.1.0 again; the user's setup seen from a client; the error cases; a plain `-e` experiment build. Results in the proof README.
