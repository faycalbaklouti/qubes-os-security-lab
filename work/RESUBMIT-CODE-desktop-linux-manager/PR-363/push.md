# Push instructions for QubesOS/qubes-desktop-linux-manager#363

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-desktop-linux-manager; Fable 5.2 was unavailable, see family.note). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit: the one-line fix in the clause that already skips unparsable progress lines, one test in the module's existing fixtures, a new commit message, no `Co-authored-by` trailer. The 0-100 clamp, the `math.isfinite()` check and the eight-case test of the current head are gone.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363 |
| Head branch | `qui-updater-finite-progress` in `faycalbaklouti/qubes-desktop-linux-manager` |
| Head on GitHub now | 931a8ba17616646051eb33081428aed325c6f90d (snapshot taken 15 Dec 12:04 UTC) |
| Bundle | `qubes-desktop-linux-manager-363.bundle`, sha256 37f3aaad64e08a23ad3f3ebfdb58876fe00cc388036d209f50ce0eabf89fcfff |
| Ref in the bundle | `refs/heads/rcdlm/363` = 50c989e9800bc3b9a65a1aa3208683cb89c8014b (unsigned) |
| Parent | 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 (upstream `main`; unchanged since 12 Dec when last read) |
| Tree of the shape round | f97668588633a3800c426f279ca6a8b58eba5f47 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `updater: ignore infinite progress values [bug:low]` |
| `git diff --shortstat` against `main` | head: 2 files, +38/-1; revision: 2 files, +36/-1 (production 1/1) |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has commented or reviewed since 15 Dec 12:04 UTC, stop and follow their word. Nobody asked for this change, so no reply goes with it (no `reply_file`).
2. In a clone of `faycalbaklouti/qubes-desktop-linux-manager` that has upstream `main`:

   ```
   git bundle verify qubes-desktop-linux-manager-363.bundle
   git fetch qubes-desktop-linux-manager-363.bundle refs/heads/rcdlm/363
   git checkout -B qui-updater-finite-progress FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print f97668588633a3800c426f279ca6a8b58eba5f47
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6), then check the tree again: it must still be f97668588633a3800c426f279ca6a8b58eba5f47.
4. Push once:

   ```
   git push --force-with-lease=qui-updater-finite-progress:931a8ba17616646051eb33081428aed325c6f90d origin HEAD:qui-updater-finite-progress
   ```

5. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-manager__363-r2/` (README by Claude Opus 5.5, style-check 0 failures, 0 warnings) and put its README permalink where FACTS.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88d8dd683b876b136d93ceadfe52861ae9a84a72/proofs/QubesOS__qubes-desktop-linux-manager__363-r2/README.md. Screenshots: the pair for the body is `363-official-again-mixed.png` (official package; no dialog on screen) and `363-patched-mixed.png`. All six show another test session's window title in the taskbar, and four show an xfce "Log out user" dialog that another session's key input opened during the run; the README says so. If you'd rather not publish those, the run log and the GUI logs carry the result on their own.
6. Set the title, and replace the body with the text the prose step writes from FACTS.md (written again from the fact list, not edited on top of the old body).

## Checks already done on this tree

- `style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-manager`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape --git <checkout> --base origin/main --last-review 2026-12-09T13:26:06Z`: 0 failures, 1 warning (`test-copy`: the new test builds the page inline like the module's other tests; a shared fixture would change unrelated tests) (`style-shape.txt`).
- CI as `.gitlab-ci.yml` runs it, in a privileged Fedora 45 container (needed for GTK's sandboxed SVG loader): 447 passed, 1 skipped (446 on `main`), pylint 10.00/10, mypy and black clean, `checks:screenshots` passes (`EVIDENCE.md`).
- Three arms of the new test: fails on `main` with OverflowError, passes, fails reverted. Container check of `main`'s symptom: "Update in progress...", Next disabled; with the fix "Update finished", Next enabled.
- Live on bare-metal Qubes OS 4.3.2: official 4.3.26, 4.3.26 plus the same line, official again (proof folder).
- Council `RCODE-dlm-363`: see SUMMARY.md for the rounds and the shape round's result on this tree.
