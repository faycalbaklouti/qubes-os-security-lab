# Lane IF3 summary: user-reported GUI issues (resumed 2026-12-12 23:35 UTC, finished 2026-12-13 00:40 UTC)

Status: done. Two user-reported qubes-manager bugs are fixed and proven end to end in a nested Qubes OS 4.3.2 lab, with full-screen screenshots of the real dom0 display. The proofs are published in the tracker and two new-PR items are queued for the judges. Nothing was posted on GitHub, mailing lists or Matrix.

| Issue | Fix (unsigned commit on upstream `main` 55a87fe) | Proof (tracker) | Judge item |
|---|---|---|---|
| QubesOS/qubes-issues#10996: Qube Manager aborts when a second operation finishes while an error message is open | `63ea5bd2bb8a` "Fix crash when a thread finishes during a message box" (`bundles/qubes-manager-10996-clear-threads.{bundle,patch}`) | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/README.md | `JUDGE-QUEUE/items/IF3-qubes-manager-10996-pr.json`, text `planned/pr-qubes-manager-10996.md` |
| QubesOS/qubes-issues#10433: the clone dialog refuses edits when the qube name has a dot | `22379863f46e` "Accept dots in the clone name and search fields" (`bundles/qubes-manager-10433-name-dot.{bundle,patch}`) | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/README.md | `JUDGE-QUEUE/items/IF3-qubes-manager-10433-pr.json`, text `planned/pr-qubes-manager-10433.md` |

The triage of the other candidates is in `triage.md`.

## Fix 1: QubesOS/qubes-issues#10996

`clear_threads()` removed a finished thread from `threads_list` only after its message box closed. The box runs a nested event loop, so a second thread's `finished` signal re-entered `clear_threads()`, which showed the first thread's message again and removed it. The outer call then failed in `remove()`. The fix removes the thread before the message box, in `qube_manager.py` and in the identical `settings.py` method, with one re-entrancy test for each.

| Two qubes that fail to start, Start/Resume, OK, OK | stock 4.3.25-1 | 4.3.25-1.0.if3.10996 (v4.3.25 + fix) |
|---|---|---|
| Dialogs | `e2e-if3-a` twice, `e2e-if3-b` never | `e2e-if3-b`, then `e2e-if3-a` |
| After the second OK | `ValueError: list.remove(x): x not in list`, `[qubes-qube-manager exited, status 134]`, SIGABRT core PID 7776 | Qube Manager still running (pid 9001), stderr empty, no new core |

Evidence: `proof/QubesOS__qubes-manager__issue-10996/logs/run-10996-before.log`, `logs/10996-before-terminal.log`, `logs/run-10996-after.log`, `shots/10996-before-05-crashed.png`, `shots/10996-after-04-manager-still-running.png`. Regression with the fix (`logs/regress-10996.log`, `shots/10996-regress-01..09`): a single failing start shows one dialog and Qube Manager continues; `e2e-if3.dot` starts and shuts down from Qube Manager without dialogs; renaming `e2e-if3-b` to `e2e-if3-c` from Qube Settings works and closes the window (the `settings.py` path).

## Fix 2: QubesOS/qubes-issues#10433

The clone name field and the Qube Manager search box used the validator `[a-zA-Z0-9_-]*`, while qube names may contain dots. `CloneVMDlg` sets the suggested name before the validator, and `QLineEdit` then undoes every edit that keeps the text invalid. The fix adds `.` to both validators. The always-disabled name field in Qube Settings has the same pattern and is left unchanged on purpose.

| Step | stock 4.3.25-1 | 4.3.25-1.0.if3.10433 (v4.3.25 + fix) |
|---|---|---|
| Clone `e2e-if3.dot`, click at the end of the name, Backspace x7, type `copy` | stays `e2e-if3.dot-clone-1` | `e2e-if3.dot-copy`; OK creates the clone (`e2e-if3.dot-copy\|Halted\|AppVM\|fedora-44-xfce\|green`) |
| Type `e2e-if3.` in the search box | `e2e-if3` | `e2e-if3.` |

Evidence: `proof/QubesOS__qubes-manager__issue-10433/logs/run-10433-before.log`, `logs/run-10433-after.log`, `shots/10433-before-04-edit-refused.png`, `shots/10433-before-05-search-drops-dot.png`, `shots/10433-after-02-name-edited.png`, `shots/10433-after-03-cloned.png`, `shots/10433-after-04-search-keeps-dot.png`. Regression with the fix (`logs/regress-10433.log`, `shots/10433-regress-01..04`): typing over the preselected name works, ` x/y+z` gives `xyz` (space, `/` and `+` still refused), and Cancel creates no qube.

## Unit tests and lint

Fedora 41 container set up like the repo's CI job (Python 3.13.9, PyQt6 6.8.1, Qt 6.8.3, pytest 8.3.4, core-admin-client `9bd168a`), logs in `logs/unit/`:

| Run | Result | Log |
|---|---|---|
| `main` 55a87fe, full suite | 422 passed, 1 skipped | `baseline-main.log` |
| `main` + only the 10996 tests | `test_321_clear_threads_nested` and `test_114_clear_threads_nested` fail with `ValueError: list.remove(x): x not in list` | `A-tests-only-on-main.log` |
| 10996 fix, full suite | 424 passed, 1 skipped, first on `f2bb5a4`, then on the final `63ea5bd` taken from `bundles/qubes-manager-10996-clear-threads.bundle` | `A-full-suite.log`, `A-full-suite-final-commit.log`, `recheck-final-commit.log` |
| `main` + only the 10433 tests | `test_08_edit_name_with_dot` (`'test.dot-clone-1' == 'test.dot-clone-10'`) and `test_237_searchbox_dot` (`'sys' == 'sys.'`) fail | `B-tests-only-on-main.log` |
| 10433 fix, full suite | 424 passed, 1 skipped | `B-full-suite.log` |
| both fixes together on `main` | the four new tests and `test_320_clear_threads` pass | `combined-new-tests.log` |

pylint 4.2.0 rates the touched modules 10.00/10 on `main` and on both branches (`lint.log`). black 24.4.2 reports the same 75 pre-existing lines on `main` and on the 10996 branch (`black-compare.log`). The lint and black runs used `f2bb5a4`, which differs from the final `63ea5bd` only in the commit subject (shortened to 53 characters).

## Build and environment

- RPMs were built with the repo's `rpm_spec/qmgr.spec.in` from `release4.3` (v4.3.25-1) plus each fix (cherry-picks `1408601c` and `5a7accc7`, both in `bundles/qubes-manager-r4.3-test-builds.bundle`). Packages are in `rpms/`, the build log is `logs/unit/rpm-build.log`, and the sha256 values are in the proof READMEs.
- Lab: nested Qubes OS 4.3.2 `if3` on aws4 (QEMU/KVM, KSM on at L0), dom0 boot_id `d9411514-f9fe-493d-b191-a52096c150c8`, Xen 4.19.6, kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36. It ran a real XFCE session on `:0` (lightdm autologin, a lab-only change), screenshots are QMP `screendump` PNGs, and input went through `xdotool` with timestamps in `logs/dom0/events.log`.
- The dom0 package swap was logged in `/root/e2e/SWAP.log` and reverted: the official qubes-manager-4.3.25-1 was reinstalled, its signature verified, `rpm -V` was clean and the file hashes matched the starting ones (`logs/dom0/restore.log`).

## Cleanup

- Lab `if3` is destroyed: qemu 747884 stopped and `/srv/e2e/if3` removed (`logs/lab-destroy.log`). The other labs (`lab1`, `if4`, `if6`, `if8`, `exp-u15-ver-1`) were not touched.
- The test image `localhost/if3-qmgr-test:41` was removed. `podman image prune -f` also removed one dangling image (`19f59c44`), most likely this lane's build layer; the other lanes' tagged images are intact (`logs/lab-destroy.log`). The temporary recheck image `localhost/if3-recheck:41` and directory `/srv/e2e/if3-recheck` used for the final-commit rerun were removed with `podman rmi` and `rm -rf` (no prune).
- The local scratch directory `/tmp/opencode/if3` was removed. Claims for #10996 and #10433 stay in `ISSUE-FIX-CLAIMS.txt`.

## Open items

- Judges: sign both commits with C639016166787AC6 (keep the trees named in the manifests), run the priority judge (proposals: `[bug:mid]` for 10996, `[bug:low]` for 10433), the clarity judge and the maintainer-view review (rule 7e), then open the two PRs on `QubesOS/qubes-manager`. They are independent and also apply together.
- Credit question for 10996: the issue text and Jayant-kernel's comment (2026-09-22) proposed the same reordering; see the manifest notes.
- Screenshots also show other lanes' throwaway qubes from the shared lab base image in the Qube Manager list; noted in the manifests.
- Optional, not queued: a short diagnosis reply on QubesOS/qubes-issues#10354 (see `triage.md`).

## Model

All steps of this resumed lane ran on claude-opus-5-5 (Anthropic). No step was refused and nothing was rerun on another model.
