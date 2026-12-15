# IF6-core-admin-linux-10392-pr: held for spacing (re-queued)

Failed gate: 2 (pacing). Every quality gate passed; the judged title and body are ready.

## Why not now
- Our newest PR in QubesOS/qubes-core-admin-linux, #255, was opened 2026-12-12 18:17:29 UTC, less than 24 hours before this judgement (2026-12-13 ~01:25 UTC). Five of our PRs are open there (#250, #251, #253, #254, #255), none merged.
- marmarek reviewed #254 on 2026-12-12 17:53 UTC and asked for a different design; lane R1's revision is queued (`items/R1-254-keyring-revision.json`, not_before 2026-12-13 17:53:53 UTC). ben: answering reviewed PRs comes before opening new ones.

## What unblocks it
Re-queued as `items/IF6-core-admin-linux-10392-pr-spaced.json` with not_before 2026-12-13T18:18:00Z. Post then if: the #254 revision has been pushed; no other new PR of ours in core-admin-linux in the previous 24 hours and no other spaced item due for it; the Matrix inbox has no `:invisiblethingslab.com` message after 2026-12-13 00:25 UTC asking to stop or slow down (follow marmarek's answer if one arrives); #10392 is still open and unassigned with no other PR; upstream `main` is still f2120f69 and #213 is unmerged (otherwise rebase, re-run `./run-tests.sh` and the two new tests).

## Judgement (done now, reusable)
- Issue: QubesOS/qubes-issues#10392 open, unassigned, filed by andrewdavidwong, confirmed on 4.3 by Euwiiwueir, `affects-4.3` added by ben-grande; no other PR.
- Maintainer view: the fix belongs in vmupdate, which has created `partial` itself since 2022 because python-apt's commit path never runs libapt's `pkgAcquire::GetLock()`. `_prepare_archive_dir()` copies libapt's `SetupAPTPartialDirectory()` rule (create under umask 022, chown to `APT::Sandbox::User`:root when root and the user exists and isn't root, chmod 0700), checked against apt's `apt-pkg/acquire.cc`. `template_debian/09_cleanup.sh` line 26 does remove `/var/cache/apt/archives` (Ubuntu too). The new test module stubs `apt`/`apt_pkg` because CI has no python3-apt; acceptable.
- Proof: live before (exact warning from the issue) / after (`partial` 0700 `_apt:root`, no warning) / regression (second Debian run, Fedora 44 DNF5) on 4.3.2 with the RPM rebuilt from release4.3 + the commit. My CI-equivalent run (`/srv/qubes-lab/runs/completion-20261212/JQ-IF6/verify-ci-aws3.log`): both new tests fail on unpatched main, `./run-tests.sh` 47 passed with the fix, `black -l80 --check vmupdate` clean, `pylint vmupdate` 10.00/10 on main and patched, `mypy` clean.
- Priority: `[bug:mid]` (raised from the lane's `[bug:low]`): user-reported twice, issue at P: default, hits every fresh Debian/Whonix template by default, and drops APT's `_apt` download sandbox; no security impact is claimed.
- Body changes: plain lead; cause and fix in short sentences, with the libapt rule named so the maintainer sees why each line exists; #213 rebase note kept, unrelated merge-tree list dropped; unit fold replaced by the CI-equivalent run with the fail-before result; key before/after lines stay visible.
- Release4.3: no separate backport PR; the body says it cherry-picks cleanly.
- Judged texts: `/srv/qubes-lab/runs/completion-20261212/JQ-IF6/planned/pr-10392-title.judged.txt`, `/srv/qubes-lab/runs/completion-20261212/JQ-IF6/planned/pr-10392-body.judged.md`. Commit: `/srv/qubes-lab/runs/completion-20261212/IF6/patches/02-qubes-core-admin-linux-10392.bundle` ref `refs/heads/fix/apt-partial-sandbox-perms` = 97f30ff0e2d582b0e1c17caaa0e90b6d57236db0, tree 33d1e359e54e1f172935ad2993696ab2f2c8cbfc; author already `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned.
