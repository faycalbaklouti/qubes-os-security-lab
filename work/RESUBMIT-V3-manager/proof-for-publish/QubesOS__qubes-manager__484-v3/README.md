# qubes-manager: a copy from Log Viewer leaves an older image on the global clipboard (QubesOS/qubes-manager#484)

A copy from Log Viewer doesn't replace an image that a qube copied to the global clipboard before. The next paste into a qube then delivers the old image instead of the log text. This needs the image clipboard of the GUI daemon and agent from `main`. The released 4.3 GUI packages copy text only.

This folder is the record for the three commits on `main` 55a87fe7 in [`patches/`](patches): a size limit, the metadata update, and the tests. Their tree is `88d847664607b471920300ddf44e0315f9fc0f20`.

## Result

The run on bare metal (`logs/live-run.log`) used the official package, the package with the change, and the official package again:

| Step | Official 4.3.25-1 | With the change | Official again |
|---|---|---|---|
| The source qube copies a 400x300 image | `.image` 480000 bytes, metadata `data_type` 1 | the same | the same |
| Log Viewer, "Copy to global clipboard" | `.bin` 471 bytes, `.source` dom0, `.image` still 480000 bytes, the image's metadata kept | `.bin` 471 bytes, `.image` 0 bytes, dom0's metadata for 471 bytes of text | as official |
| Paste into the destination qube | `IMAGE 400x300` | the log text | `IMAGE 400x300` |

These are full-screen captures after the paste. The window titles show the lab's test qubes: `rv3m484-a` is the source qube and `rv3m484-b` the destination qube. The `[dom0] Operation execution` prompt in the middle belongs to another test on the same machine. It was open before this run started and is unrelated.

Official package, the destination shows the image:

![Official 4.3.25-1: the paste delivers the image](shots/stock-paste.png)

With the change, the destination shows the log text:

![With the change: the paste delivers the log text](shots/patched-paste.png)

## Must keep working

This list was written before the run with the change. Each line is a step of the same script.

| Behaviour | Result with the change |
|---|---|
| A Log Viewer copy with the 4.3 GUI packages, `.metadata` removed first | `.metadata` created as `user:qubes 644`, and the paste delivers the text (`shots/text43-paste.png`) |
| A qube's text copy after the dom0 copy | qubes-guid rewrites that `.metadata`, and the paste delivers `rv3m484-normal` (`shots/qube-text-paste.png`) |
| Copies of 65000 and 256000 bytes | written in full, with `sent_size` 65000 and 256000 in the metadata |
| A copy of 300000 bytes | refused. The script finds the `Warning!` window and closes it, and the four clipboard files are unchanged (`300000 bytes refused; clipboard files unchanged`). The capture `shots/refused-copy.png` shows that window in the task bar only. |

## The packages

The package built from `main` needs Qubes OS 4.4 packages. So the live system got `qubes-manager-4.3.25-1` rebuilt from the tag `v4.3.25-1` with the three commits cherry-picked. Both fix commits have the same patch ids there, and the rebuilt `clipboard.py` is byte-identical to the branch (`logs/release4.3-backport.txt`).

Compared with the official package, only four source files differ: the clipboard module, the new test file, the list of sources, and the generated resource module, which embeds two timestamps (`logs/package-payload-diff.txt`).

The GUI daemon 4.4.0 and the GUI agent 4.4.2 were built from `main`. The agent went into a clone of the Fedora 44 template. Both stay the same in all three arms. The script installs and removes every package itself, compares the RPM headers with the stock packages at the end, and `rpm -V` is clean.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, memory deduplication (KSM) off, a real XFCE session on dom0's display. The script drives the qubes with `qvm-run` and the windows with `xdotool`, and every capture shows the whole screen. The script is [`scripts/live484-v3.sh`](scripts/live484-v3.sh), adapted from an earlier lane.

## Unit tests and CI

These are the CI jobs of the repository, run in a Fedora 41 container with [`scripts/ci.sh`](scripts/ci.sh):

| Run | Result |
|---|---|
| `main` | pylint 10.00/10, 422 passed, 1 skipped, screenshots job passed |
| Commit 1, the size limit | pylint 10.00/10, 422 passed, 1 skipped |
| Commit 2, the metadata | pylint 10.00/10, 422 passed, 1 skipped |
| Commit 3, the tests | pylint 10.00/10, 427 passed, 1 skipped |
| The new tests on `main`, with only the two path constants added (`logs/base-adjust.diff`) | 4 failed, 1 passed |
| The new tests with the change reverted, constants kept | 4 failed, 1 passed |

The passing case is the copy of exactly 256000 bytes, which `main` accepts too. The two path constants let the test fixture point the clipboard files at a temporary directory.

## Not covered

The GUI agent's exit on more than 256000 bytes is the code of the open QubesOS/qubes-gui-agent-linux#278 and was not run. The live run shows only the refusal. Nobody installed the package of `main` on a live system.

## Earlier attempts

The first attempt stopped at its first paste. The script searched for the helper window by a title with the qube name in front, and the GUI daemon here doesn't add it (`logs/live-attempt-stopped-at-first-paste.log`). After a fix to the search, a second complete run used the previous revision of the code, before an empty copy counted as cleared, with the same results (`logs/live-run-previous-revision.log`). Each attempt restored the stock packages and removed its qubes.

## Files

| Path | Content |
|---|---|
| `logs/live-run.log` | the run with the final code: versions, every step, the clipboard files after each step |
| `logs/ci-*.log` | CI jobs on `main`, on each commit and the two arms |
| `logs/package-payload-diff.txt`, `logs/release4.3-backport.txt` | the package comparison and the backport check |
| `shots/` | full-screen captures of each step |
| `patches/` | the three commits |
| `scripts/` | the live script, the CI and RPM build scripts and their container files |

Written with AI assistance: AI models wrote the change, ran these tests and wrote this page, and nothing was checked by hand.
