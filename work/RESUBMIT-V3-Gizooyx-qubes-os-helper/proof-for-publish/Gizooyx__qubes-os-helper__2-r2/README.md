# Gizooyx/qubes-os-helper#2, revised: copy only the requested folder or formula from a qube

When qubes-os-helper copies a folder or a Salt formula from a qube into dom0, the qube decides what dom0 receives. On Qubes OS 4.3.2, a qube standing in for a compromised one replaced dom0's `.bashrc` and wrote a top file and a module folder into the Salt folder as root. It also planted a symlink that a later copy wrote through, and a hard link made dom0's shell history part of a fetched folder, which the File transfer tab then sent back to the qube. With the revised pull request, each of these is refused or has no effect, and ordinary folders, files and formulas copy as before.

The revision has two commits on `main` at `53da352`: `COMMIT_FIX` changes `qubes_helper/core.py`, and `COMMIT_TESTS` adds four tests to `tests/test_core.py`. Its tree is `TREE_HASH`.

## How it was run

- dom0 is a bare-metal Qubes OS 4.3.2 install with Xen 4.19.6, kernel 6.18.66, GNU tar 1.35 and qubes-core-dom0 4.3.53. Kernel samepage merging is off.
- The source qube is a throwaway Fedora 44 qube without network. For the test folders, a wrapper in front of `tar` sends a prepared archive instead of the requested folder; every other call runs the real `tar`.
- dom0 runs the helper's own code. Each case calls the function the tab calls, with the arguments the tab passes, and runs the generated script with `bash -c`, as the GUI's command runner does.
- Scratch folders stand in for the home folder and `/srv/salt`. The scratch home folder already holds a `.bashrc` and a `.bash_history`, and the scratch Salt folder holds a top file.
- Each case ran with three versions of `core.py`: `main`, the revision, and the revision with its fix commit reverted, which gives back the file on `main` (git blob `98d2c47`). The revision's file is blob `6da50be`.

## Results

| Case | `main` and reverted | Revision |
|---|---|---|
| Salt formulas tab, Detect | lists `_grains`, `_modules`, `my-valid-formula`, `top.sls` | lists `my-valid-formula` |
| Fetch a folder into the home folder; the archive also holds `.bashrc` | dom0's `.bashrc` replaced by the qube's | `.bashrc` unchanged |
| Copy a formula into `/srv/salt`; the archive also holds `top.sls` and `_modules/` | both written, as root | neither written |
| Fetch a truncated archive holding a symlink, then fetch again through the link | the link stays, and the second fetch writes `planted.txt` outside the destination | nothing extracted, nothing written outside |
| Fetch a folder with a symlink followed by 100,000 entries, 3 runs | the link extracted in 3 of 3 | refused in 3 of 3 |
| Fetch a folder holding a hard link to `.bash_history`, then send it to the qube with the File transfer tab | the qube reads dom0's `.bash_history` | refused at the fetch |
| Fetch a folder named `--to-command=touch PWNED` | copied, nothing run | copied, nothing run |
| A plain folder, a folder with a space in its name, a single file, a valid formula | copied, SHA-256 matches | copied, SHA-256 matches |
| A folder holding two names for one file | copied | refused |

The last row is the one behaviour change. The listing can't tell a hard link between two files of the folder from one that names a file dom0 already has, so the revision refuses both.

The folder named like a tar option checks that the revision, which now passes the requested name to `tar`, takes it as a name. `tar-option-check.log` shows what the `--` before the name prevents: without it, GNU tar read that name as an option and ran the command.

`trace-2026-12-15-symlink-only-check.log` ran the same cases on 15 Dec with an earlier draft, which extracted only the requested name but refused only symlinks. That draft blocked every case except the hard link, where the qube still read dom0's `.bash_history`. So the revision accepts only plain files and folders.

Copied formula files keep the owner and mode bits from the archive, as before. `dom0-facts.log` shows why that gives a qube nothing: `/srv/salt` is `drwxr-x--- root:root` as packaged, the desktop user can't enter it, and that user already has passwordless root.

## Unit tests

`pytest tests/` passes 119 tests on `main`, 119 at the fix commit and 123 at the tests commit. The four new tests fail on `main` and with the fix commit reverted. Undoing one part of the fix at a time fails only the test for that part, and the truncated-archive test failed 20 of 20 runs on `main` and passed 20 of 20 with the fix (`unit-tests.log`). ruff 0.6.9, which the repository's pre-commit configuration pins, reports the same three findings on `main` and on the revision (`lint.log`).

## Not covered

The GUI itself wasn't clicked through. The run calls the same functions with the same arguments and runs the scripts the way the GUI's command runner does. The other direction, from dom0 to a qube, extracts inside the qube and isn't changed.

## Models used for each step

| Step | Model |
|---|---|
| Finding | not recorded; an AI model in the audit's passes of 9 to 12 Dec |
| First version of the patch, replaced by this revision | Gemini 4 Carbon |
| Rewrite of the patch, 15 Dec | Claude Opus 5.5 |
| This revision: type check, message, docstring, commit split, tests commit message | Claude Opus 5.5 |
| Unit-test runs, live run and this page | Claude Opus 5.5 |
| Plan and patch reviews | REVIEW_MODELS |
| Pull request text | TEXT_MODELS |

## Files

- `trace-live.log`: the run above, as printed.
- `trace-2026-12-15-symlink-only-check.log`: the same cases for the earlier draft that refused only symlinks.
- `unit-tests.log`: the unit-test runs from `harness/arms.sh`.
- `lint.log`: ruff and black on `main` and on the revision.
- `tar-option-check.log`: a member name passed to `tar` with and without `--`.
- `dom0-facts.log`: the sudo rule, the login accounts and the mode of `/srv/salt` in dom0.
- `harness/qube_setup.sh`: prepares the source qube, run as root in it.
- `harness/run_all.sh`: runs every case in dom0, as root, for each version.
- `harness/run_variant.py`: the cases for one version, run by `run_all.sh` as the desktop user.

## Running it again

Create a qube named `untrusted-src` without network. Copy `harness/` to `/var/tmp/qoh-e2e/harness/` in dom0, and put each version of `core.py` in `/var/tmp/qoh-e2e/core/<version>/core.py` with its git blob hash in a file named `blob` beside it. Then run in dom0:

```
qvm-run -u root --pass-io untrusted-src 'bash -s' < /var/tmp/qoh-e2e/harness/qube_setup.sh
sudo bash /var/tmp/qoh-e2e/harness/run_all.sh
```

The qube and folder names in these files are role names, `untrusted-src` and `/var/tmp/qoh-e2e`. The run itself used names unique to the shared test host.
