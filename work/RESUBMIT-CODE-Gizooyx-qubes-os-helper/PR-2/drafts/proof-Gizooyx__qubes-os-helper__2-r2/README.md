# Gizooyx/qubes-os-helper#2, revised: copy only the requested folder or formula from a qube

When qubes-os-helper copies a folder or a Salt formula from a qube into dom0, the qube decides what dom0 receives. On Qubes OS 4.3.2, a qube replaced dom0's `.bashrc` and wrote a top file and a module folder into `/srv/salt` as root. It also planted a link that a later copy wrote through. A hard link made dom0's shell history part of a fetched folder, and the File transfer tab then sent that history back to the qube. With the revised pull request each of these is refused or has no effect, and ordinary folders, files and formulas copy as before.

## How it was run

- dom0 is a bare-metal Qubes OS 4.3.2 install with Xen 4.19.6, kernel 6.18.66, GNU tar 1.35 and qubes-core-dom0 4.3.53.
- The source qube is a throwaway Fedora 44 qube without network. It stands in for a compromised qube. For the test folders, a wrapper in front of `tar` sends a prepared archive instead of the requested folder. Every other call runs the real `tar`.
- dom0 runs the helper's own code. Each case calls the function the tab calls, with the arguments the tab passes, and runs the generated script with `bash -c` as the GUI's command runner does.
- Scratch folders stand in for the home folder and `/srv/salt`. The scratch home folder already holds a `.bashrc` and a `.bash_history`, and the scratch Salt folder holds a top file.
- Each case ran with three versions of `core.py`: main at 53da352, the revision, and the revision reverted, which is the same file as main. The revision's tree is `TREE_HASH`.

## Results

| Case | main and reverted | Revision |
|---|---|---|
| Salt formulas, Detect | lists `_grains`, `_modules`, `my-valid-formula`, `top.sls` | lists `my-valid-formula` |
| Fetch a folder into the home folder; the archive also holds `.bashrc` | dom0's `.bashrc` replaced by the qube's | `.bashrc` unchanged |
| Copy a formula into `/srv/salt`; the archive also holds `top.sls` and `_modules/` | both written, as root | neither written |
| Fetch a truncated archive holding a symlink, then fetch again through the link | the link stays, and the second fetch writes `planted.txt` outside the destination | nothing extracted, nothing written outside |
| Fetch a folder with a symlink followed by 100,000 entries, 3 runs | the link extracted in 3 of 3 | refused in 3 of 3 |
| Fetch a folder holding a hard link to `.bash_history`, then send it to the qube with the File transfer tab | the qube reads dom0's `.bash_history` | refused at the fetch |
| A plain folder, a folder with a space in its name, a single file, a valid formula | copied, SHA-256 matches | copied, SHA-256 matches |
| A folder holding two names for one file | copied | refused |

The last row is the one behaviour change. The listing can't tell a hard link between two files of the folder from one that points at a file dom0 already has, so the revision refuses both.

`trace-live-denylist-variant.log` runs the same cases with an earlier draft that kept the stock check, which refuses only symlinks. That draft blocks every case above except the hard link, where the qube still reads dom0's `.bash_history`. So the revision accepts only plain files and folders.

## Unit tests

`pytest tests/` passes 119 tests on main and 123 with the revision. The four new tests fail on main and with the revision reverted. Each one also fails alone when only its part of the change is reverted (`unit-tests.log`).

## Files

- `trace-live.log`: the run above, as printed.
- `trace-live-denylist-variant.log`: the same cases for the earlier draft.
- `unit-tests.log`: the unit-test runs from `harness/arms.sh`.
- `harness/qube_setup.sh`: prepares the source qube, run as root in it.
- `harness/run_all.sh`: runs every case in dom0, as root, for each version.
- `harness/run_variant.py`: the cases for one version, run by `run_all.sh` as the desktop user.

To run it again, create a qube named `untrusted-src` without network. Then put the harness and each version of `core.py` where `run_all.sh` expects them, each version with its blob hash beside it, and run in dom0:

```
qvm-run -u root --pass-io untrusted-src 'bash -s' < /var/tmp/qoh-e2e/harness/qube_setup.sh
sudo bash /var/tmp/qoh-e2e/harness/run_all.sh
```

Qube and folder names in these files are role names, `untrusted-src` and `/var/tmp/qoh-e2e`. The run itself used names unique to the shared test host.

Models used: finding by an unrecorded model, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by REVIEW_MODELS, text by Claude Opus 5.5.

Written with AI assistance.
