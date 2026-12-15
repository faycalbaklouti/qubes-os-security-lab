# QubesOS/qubes-core-admin-linux#250: only numbers from 0 to 100 count as progress

This folder records the revision of 15 Dec 2026 of
https://github.com/QubesOS/qubes-core-admin-linux/pull/250. The commit under test is `a6a034eaded9` on main
`2532b67d2b53`, "vmupdate: accept only progress values from 0 to 100". Its tree is
`997702d4ceba459ada53f493a7c5a3564b340d3c`, and its patch is in this folder. The revision drops the PR's second
commit, which changed how the progress bars print. The earlier record, with both commits, is at
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/79b5d748342d356a2da9adb4b13c4ff855271f9c/proofs/QubesOS__qubes-core-admin-linux__250/README.md

## What the commit changes

qubes-vm-update reads the progress of a qube from the last word of each line that the update agent in the qube
writes to stderr. On main, any word that `float()` accepts counts, so "nan", "inf" and numbers outside 0 to 100 do
too. A line of only spaces makes the reader fail. With the commit, only a number from 0 to 100 counts, and any other
line goes on as text. The agent reports its stages as numbers from 0.00 to 100.00, so their progress is unchanged.

## Environment

- Qubes OS 4.3.2 on bare metal, with kernel samepage merging off. All runs used one dom0 boot,
  `boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- dom0 kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6, with `python3-qubesadmin-4.3.36` and the updater GUI from
  `qubes-desktop-linux-manager-4.3.26`. The first lines of `logs/t250c1.log` list them.
- Two throwaway templates are clones of `fedora-44-xfce` without a net qube. They are named `test-upd-odd` and
  `test-upd-normal`. A test hook in each prints the progress lines of the case and then exits as "no updates"
  (`scripts/test_sitecustomize.py`, `scripts/setup.sh`). It stands in for a broken or compromised template.

## Builds and how they ran

All RPMs come from one recipe in a Fedora 41 container (`scripts/rpmb.sh`). The build log for this commit is
`logs/build-all-r3.log`, and the main build is the earlier run's, from the same main `2532b67`. Each arm runs the
`vmupdate` package from its RPM, loaded with `PYTHONPATH`, so dom0's installed packages stay as they are.

main imports `qubesadmin.utils.shutdown`, which python3-qubesadmin 4.3.36 doesn't have yet. So both arms also load
qubesadmin from qubes-core-admin-client main `e0746d6`, through `PYTHONPATH`. They differ only by this commit. In the RPM, `vmupdate/qube_connection.py` matches git (sha256 `58f756d6156d4aa0`).

The arms ran in this order: main, this commit, main again (`scripts/t250c1.sh`, then `scripts/t250c1-inf.sh`).

## Results

| The test template's agent prints | main | this commit | main again |
|---|---|---|---|
| nan, 250, -3, 20.0, inf, 40.0, 100.0, with the terminal progress bars | exit 1 with `ValueError: cannot convert float NaN to integer`, and the template stays running | exit 0, the bar goes 0, 20, 40, 100 | exit 1, the same error, and the template stays running |
| the same values with `--just-print-progress`, which the updater GUI reads | `updating nan` for every later value | `updating 0.0`, `20.0`, `40.0`, `100.0` | `updating nan` for every later value |
| 20.0, inf, 40.0, 100.0, with `--just-print-progress` | two `updating inf` lines, then `updating nan` | `updating 0.0`, `20.0`, `40.0`, `100.0` | two `updating inf` lines, then `updating nan` |
| 20.0, a line of only spaces, 40.0, 100.0, with `--just-print-progress` | `done error`, exit code 26 | `done no_updates`, exit 0 | `done error`, exit code 26 |
| 25.0, 50.0, 75.0, 100.0 for both templates, with `--just-print-progress` | 36 lines, `done no_updates` | the same 36 lines | the same 36 lines |

The second template prints 25.0, 50.0, 75.0 and 100.0 in every case, and it finished with `done no_updates` in every
run. For the updater GUI, `scripts/gui_handler_check.py` feeds the output of each arm to the line handler of the GUI
(`ProgressPage.handle_err_line` of the installed qubes-desktop-linux-manager), with stand-ins for its rows. On
main's output it raises `OverflowError: cannot convert float infinity to integer` on both `updating inf` lines. On
this commit's output no line makes it raise. The GUI window itself was not run.

## Unit tests, lint and CI

`scripts/ci-run.sh` runs the CI jobs of the repository in the GitLab CI image, as its non-root user. As in CI, the
tests get qubes-core-admin-client `e0746d6` on `PYTHONPATH`. The output is in `logs/ci-run-r3.log`.

| Tree | black and pylint | mypy | `./run-tests.sh` |
|---|---|---|---|
| main `2532b67` | pass, 10.00/10 | no issues | 45 passed |
| this commit | pass, 10.00/10 | no issues | 47 passed |
| main with this commit's test file | not run | not run | 2 failed, 45 passed |

The new test has two cases. One feeds numbers: nan, inf, -Infinity, 1e999, -3 and 250 between normal values. The
other feeds text: a line of spaces, words, an escape sequence and a dom0 progress line. On main, the first case takes
nan, inf and the numbers out of range as progress. The second one fails with `IndexError`.

## Not covered

- The dom0 update path (`qubes-dom0-update --just-print-progress`) wasn't run. Its lines, such as `dom0 updating
  0.0`, are in the unit test.
- The updater GUI window: only its line handler was run, on the captured output.

## Files

- `0001-vmupdate-accept-only-progress-values-from-0-to-100.patch`: the commit under test.
- `logs/t250c1.log` and `logs/t250c1-inf.log`: the runs. `logs/outputs/`: each run's raw output.
- `logs/build-all-r3.log`: the build and hashes. `logs/ci-run-r3.log`: the CI jobs.
- `scripts/`: everything that produced the logs.

Models used: patch by Claude Opus 5.5, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
