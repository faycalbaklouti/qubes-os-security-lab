# Extraction checks behind arkenoi/qubes-dispvm-fetch#1

The test fed the dom0 fetch script hostile archives using real `curl` and `tar` and a simulated disposable. On the stock script, 10 of 15 hostile archives in `--sha256` mode passed with `SHA-256 verified in dom0`, and several put extra files such as `install.sh` into the output. In `--file` mode 12 of 15 passed. On the patched script all 39 checks passed, including a `--git` clone of a multi-file tree.

The checks did not run in dom0. The live test in dom0 with real disposables is in [arkenoi__qubes-dispvm-fetch__2](../arkenoi__qubes-dispvm-fetch__2/README.md), and the test of the current PR branch in [arkenoi__qubes-dispvm-fetch__2-r2](../arkenoi__qubes-dispvm-fetch__2-r2/README.md).

## Result

| Archives | Stock script | Patched script |
|---|---|---|
| `--sha256` mode, 15 hostile archives | 10 accepted (`rc=0`) | all 15 rejected |
| `--file` mode, 15 hostile archives | 12 accepted | all 15 rejected |
| `--sha256` and `--file` modes, 4 legitimate archives each | accepted | accepted |
| `--git` mode, a multi-file tree | accepted | accepted |
| Total | 17 of 39 checks pass | 39 of 39 pass |

The hostile archives add a sibling file before or after the requested one, a subdirectory, a hard link or symlinks. Others carry a `.git/config`, a pax rename, a name that differs only in case, a duplicate or directory target, or a `../` path. Each line lists the case, expected and actual results, and files written. The log starts with 25 checks that pass before and after the fix.

## Files

- [`t05-dispvm-fetch.log`](t05-dispvm-fetch.log), 11277 bytes.

Only host names, addresses and instance IDs would be replaced for publication.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
