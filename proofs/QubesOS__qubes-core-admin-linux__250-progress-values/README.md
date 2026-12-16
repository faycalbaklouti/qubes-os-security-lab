# QubesOS/qubes-core-admin-linux#250: only numbers from 0 to 100 count as progress

This folder is the test record for https://github.com/QubesOS/qubes-core-admin-linux/pull/250 as revised on
16 Dec 2026. The branch has two commits on main `3cddca7`:

| Commit | Subject | Tree |
|---|---|---|
| `ad22ef6a3ca1` | vmupdate: accept only progress values from 0 to 100 | `53f6a748f5c7` |
| `756308e69f0d` | vmupdate: test which stderr lines count as progress | `336b6cd93c05` |

The commits on GitHub are signed, so their hashes differ from these. The trees stay the same.
Both patches are in this folder. The earlier record, from when the PR also changed how the progress bars print, is at
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/79b5d748342d356a2da9adb4b13c4ff855271f9c/proofs/QubesOS__qubes-core-admin-linux__250/README.md

## What the fix changes

qubes-vm-update reads the progress of a qube from the last word of each line that the update agent in the qube
writes to stderr. On main, any word that `float()` accepts counts, so "nan", "inf" and numbers outside 0 to 100 count
too. A line of only spaces makes the reader fail. With the fix, only a number from 0 to 100 counts, and any other
line goes on as text. The agent reports its stages as numbers from 0.00 to 100.00, so their progress is unchanged.

## Live run on Qubes OS

The live run is from 15 Dec 2026. It tested the same fix when it sat on main `2532b67`. The file it changes,
`vmupdate/qube_connection.py`, is byte for byte the same on this branch (sha256 starting `58f756d6156d4aa0`, as in
the first lines of `logs/t250c1.log`). Under `vmupdate/`, main `3cddca7` differs from `2532b67` only by one new test
file for another feature, `vmupdate/tests/test_export_repo_keys.py`. So the code that ran is the code on the branch.

- Qubes OS 4.3.2 on bare metal, with kernel samepage merging off. All runs used one dom0 boot.
- dom0 kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6, with `python3-qubesadmin-4.3.36` and the updater GUI from
  `qubes-desktop-linux-manager-4.3.26`.
- Two throwaway templates were cloned from `fedora-44-xfce` without a net qube: `test-upd-odd` and
  `test-upd-normal`. A test hook in each prints the progress lines of the case and then exits as "no updates"
  (`scripts/test_sitecustomize.py`, `scripts/setup.sh`). It stands in for a broken or compromised template.
- Every RPM was built from one recipe in a Fedora 41 container (`scripts/rpmb.sh`, `logs/build-all-r3.log`). Each arm
  runs the `vmupdate` package from its RPM, loaded with `PYTHONPATH`, so dom0's installed packages stay as they are.
  main imports `qubesadmin.utils.shutdown`, which python3-qubesadmin 4.3.36 doesn't have yet. So both arms also load
  qubesadmin from qubes-core-admin-client main `e0746d6`. The only difference between the arms is the fix.
- The arms ran in this order: main, the fix, main again (`scripts/t250c1.sh`, then `scripts/t250c1-inf.sh`).

| The test template's agent prints | main | the fix | main again |
|---|---|---|---|
| nan, 250, -3, 20.0, inf, 40.0, 100.0, with the terminal progress bars | exit 1 with `ValueError: cannot convert float NaN to integer`, and the template stays running | exit 0, the bar goes 0, 20, 40, 100 | exit 1, the same error, and the template stays running |
| the same values with `--just-print-progress`, which the updater GUI reads | `updating nan` for every later value | `updating 0.0`, `20.0`, `40.0`, `100.0` | `updating nan` for every later value |
| 20.0, inf, 40.0, 100.0, with `--just-print-progress` | two `updating inf` lines, then `updating nan` | `updating 0.0`, `20.0`, `40.0`, `100.0` | two `updating inf` lines, then `updating nan` |
| 20.0, a line of only spaces, 40.0, 100.0, with `--just-print-progress` | `done error`, exit code 26 | `done no_updates`, exit 0 | `done error`, exit code 26 |
| 25.0, 50.0, 75.0, 100.0 for both templates, with `--just-print-progress` | 36 lines, `done no_updates` | the same 36 lines | the same 36 lines |

The second template prints 25.0, 50.0, 75.0 and 100.0 in every case, and it finished with `done no_updates` in every
run. For the updater GUI, `scripts/gui_handler_check.py` passes the output of each arm to the GUI's line handler
(`ProgressPage.handle_err_line` of the installed qubes-desktop-linux-manager), with stand-ins for its rows. On
main's output it raises `OverflowError: cannot convert float infinity to integer` on both `updating inf` lines. On
the fix's output no line makes it raise.

## Unit tests, lint and CI

`scripts/ci-checks.sh` runs the repository's CI jobs in the GitLab CI image as its non-root user, with
qubes-core-admin-client on `PYTHONPATH` as CI does. The output is in `logs/ci-run-v3.log`, and the trees are listed
in `logs/TREES-v3.txt`.

| Tree | black and pylint | mypy | `./run-tests.sh` |
|---|---|---|---|
| main `3cddca7` | pass, 10.00/10 | no issues | 59 passed |
| the fix commit | pass, 10.00/10 | no issues | 59 passed |
| the test commit | pass, 10.00/10 | no issues | 61 passed |
| main with the new test | not run | not run | 2 failed, 59 passed |
| the test commit with the fix reverted | not run | not run | 2 failed, 59 passed |

The new test has two cases. One case feeds numbers: nan, inf, -Infinity, 1e999, -3 and 250 between normal values,
and a number after 100. The other feeds text: a line of spaces, words, an escape sequence and a dom0 progress line.
Without the fix, the first case takes nan, inf and the numbers out of range as progress. The second fails with
`IndexError`.

## Not covered

- The dom0 update path (`qubes-dom0-update --just-print-progress`) wasn't run. Its line form, such as
  `dom0 updating 0.0`, is in the unit test.
- The updater GUI window wasn't run. Only its line handler ran, on the captured output.

## Files

- `0001-...patch`, `0002-...patch`: the two commits.
- `logs/t250c1.log` and `logs/t250c1-inf.log`: the live runs. `logs/outputs/`: each run's raw output.
- `logs/build-all-r3.log`: the RPM builds and file hashes. `logs/ci-run-v3.log`: the CI jobs on this branch.
  `logs/ci-run-r3.log`: the CI jobs of 15 Dec, on `2532b67`.
- `scripts/`: everything that produced the logs.

Models used: finding not recorded (8 Dec); fix, test, live run, CI runs and this page by Claude Opus 5.5; plan, patch and shape reviews by GPT 6.3 Astra (on 15 Dec also Gemini 4 Neon and Claude Opus 5.5); PR description by Claude Opus 5.5, cut round by GPT 6.3 Astra.

Written with AI assistance: AI models wrote the fix, the test and this page and ran every test on it, with nothing checked by hand.

<!-- models: QubesOS/qubes-core-admin-linux#250 -->
## Models used for each step of QubesOS/qubes-core-admin-linux#250

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | Claude Opus 5.5 (this lane, both commits; the live run of 15 Dec by lane RESUBMIT-CODE-core-admin-linux, Claude Opus 5.5, tested the byte-identical vmupdate/qube_connection.py) |
| text | Claude Opus 5.5 (prose_writer.py, clean context), cut rounds by GPT 6.3 Astra |
| review | GPT 6.3 Astra: plan round 1, patch round 2, shape round 3 (ship, tree 336b6cd9), GPT 6.3 Astra: prose rounds 1-2 |
| finding | not recorded (8 Dec) |
<!-- /models: QubesOS/qubes-core-admin-linux#250 -->
