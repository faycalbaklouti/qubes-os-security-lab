# Push instructions for QubesOS/qubes-desktop-linux-manager#366

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-desktop-linux-manager; Fable 5.2 was unavailable, see family.note). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit. The production code (`qui/devices/actionable_widgets.py`) is byte for byte the PR head's (blob 61a39bc3), typed again by this lane because the first version's author model is not on record. The test is new: it reuses `make_device()` and `make_vm()` of `qui/tests/test_device_input_warning.py` instead of an 18-line `MagicMock` helper, and checks four labels with three names. The commit message is new, with no `Co-authored-by` trailer.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366 |
| Head branch | `fix/qui-devices-escape-markup` in `faycalbaklouti/qubes-desktop-linux-manager` |
| Head on GitHub now | cc17bfb885d1fb502e3db5777252b96b96764405 (snapshot taken 15 Dec 12:04 UTC) |
| Bundle | `qubes-desktop-linux-manager-366.bundle`, sha256 ffadf7d5469a4c615954d93a7e20b6e0e24c6f0746ba0dfbf8e4284e40178182 |
| Ref in the bundle | `refs/heads/rcdlm/366` = 2067215f7b8337b538ae2aedd88232c5338ef2b4 (unsigned) |
| Parent | 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 (upstream `main`; unchanged since 12 Dec when last read) |
| Tree of the shape round | f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | unchanged: `qui-devices: escape device names before Pango markup [bug:low]` |
| `git diff --shortstat` against `main` | head: 2 files, +56/-4; revision: 2 files, +34/-7 (production 9/4, unchanged) |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has commented or reviewed since 15 Dec 12:04 UTC, stop and follow their word. marmarta's request of 11 Dec (test on a real Qubes OS system, screenshots for GUI PRs) was answered on 12 Dec and is answered again by the new proof; nobody asked for a code change, so no reply goes with this revision (no `reply_file`).
2. In a clone of `faycalbaklouti/qubes-desktop-linux-manager` that has upstream `main`:

   ```
   git bundle verify qubes-desktop-linux-manager-366.bundle
   git fetch qubes-desktop-linux-manager-366.bundle refs/heads/rcdlm/366
   git checkout -B fix/qui-devices-escape-markup FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6), then check the tree again: it must still be f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4.
4. Push once:

   ```
   git push --force-with-lease=fix/qui-devices-escape-markup:cc17bfb885d1fb502e3db5777252b96b96764405 origin HEAD:fix/qui-devices-escape-markup
   ```

5. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r2/` (README by Claude Opus 5.5, style-check 0 failures, 1 warning in its file list) and put its README permalink where FACTS.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e9827506426a759c31e13dc1a6404ad158db5239/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/README.md. The pair for the body is `366-official-menu.png` and `366-patched-menu.png` (full dom0 screen; only the throwaway qube `test-usb` and dom0's microphone appear). The submenu screenshots stay internal (`PR-366/live-internal/`), because their attach lists show other test sessions' qubes.
6. Replace the body with the text the prose step writes from FACTS.md (written again from the fact list). Keep `Fixes QubesOS/qubes-issues#11384` in the PR text.

## Checks already done on this tree

- `style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-manager`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape --git <checkout> --base origin/main --last-review 2026-12-11T22:45:17Z`: 0 failures, 1 warning (`old-tests`: the three replaced test lines extend the module docstring and add `make_device()`'s optional description; no assertion removed) (`style-shape.txt`).
- CI as `.gitlab-ci.yml` runs it, in a privileged Fedora 45 container: 447 passed, 1 skipped (446 on `main`), pylint 10.00/10, mypy and black clean, `checks:screenshots` passes.
- Three arms of the new test: fails on `main` (GTK can't parse the markup, the label is empty), passes, fails reverted.
- Live on Qubes OS 4.3.2 (nested lab): official 4.3.26, 4.3.26 plus the same hunks, official again (proof folder).
- Council `RCODE-dlm-366`: see SUMMARY.md for the rounds and the shape round's result on this tree.
