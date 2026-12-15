# IF6-desktop-linux-manager-10117-pr: posted

Opened https://github.com/QubesOS/qubes-desktop-linux-manager/pull/368 at 2026-12-13 01:24 UTC (judge JQ-IF6, Opus 5.5).

- Title: `qui-updater: refresh details pane on selection changes [bug:low]`
- Head: `faycalbaklouti:fix/updater-selection-details` = `2818fba1928b2828a81af8d51883146758c58422`, signed with C639016166787AC6 (`git commit --amend --no-edit -S`, author and message kept; author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`). Tree `8a72d62e360cab80cf5c91bcd308d352afd0bc6c` = the lane's unsigned `9e98d775` = the tree I tested. Base `main` 364dc8a94d3d.
- Checks after opening: GitHub verification `verified: true (valid)`; `policy/qubesos/code-signing` success ("Signed with C639016166787AC6"); `policy/qubesos/maintainer-tag` pending (normal); GitLab pipeline running. Body renders: 4 screenshots (200, image/png), 5 balanced folds, table, last line `Written with AI assistance.`, `Fixes QubesOS/qubes-issues#10117`.
- Body: `/srv/qubes-lab/runs/completion-20261212/JQ-IF6/planned/pr-10117-body.judged.md`. Fork `main` was fast-forwarded to upstream (merge-upstream API) before the push; nothing of ours is on the fork's `main`.

## Gates
1. Issue: QubesOS/qubes-issues#10117 open, unassigned, filed by deeplow (user), confirmed on 4.3 by deeplow and jmynes, `affects-4.3` added by ben-grande; no cross-referenced PR; only our tracker proof commit references it. The reporter called it "probably too much of an edge-case", but no maintainer declined it, and the PR also fixes a deterministic second trigger (sorted summary table).
2. Maintainer view: smallest idiomatic GTK fix (follow `Gtk.TreeSelection::changed`, read the row object from model column 0); +7/-2 production lines; the shared `list_store` between progress and summary lists (both sortable) is the real cause of the wrong-qube case; tests follow the existing fixtures. Spacing: our previous new PR here was #366 (2026-12-11 20:39 UTC, 28.7 h before); no desktop-linux-manager spaced item; JQ-IF4 had claimed IF4-dlm-missing-device-rules-10896 but had not posted (no done/held record, no PR) at the final check at 01:24 UTC. Reviewed PRs first: marmarta's request on #366 (test on real Qubes, screenshots) was already answered there; #363 only got the Low priority label. **The next new PR in this repo should wait until after 2026-12-14 01:24 UTC.**
3. Proof: live before/after on Qubes OS 4.3.2 dom0 with the shipped RPM rebuilt from release4.3 + this commit, full-screen QMP captures checked by eye (before: `test-vm-b` highlighted, pane on `test-vm-a`; after: pane on `test-vm-b`, for both triggers). My CI-equivalent run on aws3 (Fedora 41 container, boot_id b09c74d7, log `/srv/qubes-lab/runs/completion-20261212/JQ-IF6/verify-ci-aws3.log`): the 2 new tests fail on unpatched main (2 failed, 12 passed), `xvfb-run ./run-tests.sh` 448 passed / 1 skipped with the fix, `black -l88 --check .` clean, `pylint --rcfile=.pylintrc qui qubes_config` 10.00/10 on main and patched, `mypy` clean. `git merge-tree` clean against #363 and #365 (same files). Backport: cherry-picks cleanly to release4.3 (lane); mentioned in the body, no separate release4.3 PR (maintainers cherry-pick; a second PR would only add review load).
4. Matrix: `matrix-inbox.jsonl` has no message from an `:invisiblethingslab.com` sender after 2026-12-13 00:25 UTC (only ben's of 12 Dec 15:29 and 17:58 UTC, before the window; the user's question at 00:25 UTC is unanswered).

## Priority call
`[bug:low]`: a misleading UI mismatch between the highlighted row and the details pane; no data loss or security effect, and clicking the row again shows the right log. Kept the lane's suffix.

## Body changes (vs the lane's draft)
- Plain lead ("the details pane can show the log of a different qube than the one highlighted"), mechanism in short sentences with fewer identifiers; the sorted case now names the real cause (progress and summary lists share one `Gtk.ListStore`).
- Kept only the merge-tree note that matters (#363 and #365 touch the same files); dropped #350/#325.
- Tested paragraph split up, and it now says the test qubes failed to start in the lab, which explains the start error visible in every screenshot.
- Before/after folds retitled: they only hold versions and clicks, the result is in the screenshots.
- Regression fold: one factual note on the asyncio `no running event loop` traceback (frames in `qubesadmin.events`, untouched code; not repeated with stock) instead of leaving it unexplained.
- Unit fold: replaced the `qui/updater`-only run with its pylint statistics tables by my CI-equivalent run, including the fail-before result.
- Title and `[bug:low]` unchanged.
