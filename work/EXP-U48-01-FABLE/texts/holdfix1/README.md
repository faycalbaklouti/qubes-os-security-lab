# fwupd contrib/qubes: dom0 requires a PKCS#7 signature on metadata from the UpdateVM

Upstream fwupd's Qubes OS wrapper lets dom0 trust firmware metadata from the UpdateVM without a valid signature, as long as the jcat file lists a matching checksum. The fix adds the check that the Qubes OS package already carries downstream. OpenSSL verifies the detached PKCS#7 signature over the exact metadata file against the LVFS CA. This page holds the runs behind the pull request, on a bare-metal Qubes OS 4.3.2 dom0.

## What the runs show

| Code in dom0 | Forged metadata, checksum-only jcat | LVFS-signed metadata |
|---|---|---|
| fwupd 2.1.10, unmodified | accepted into the trusted metadata directory | not run |
| `main` at c1774c693 | accepted | `refresh` and `update-heads` pass |
| the branch: fix 5dcb49da0, tests b28e27ba2 | refused, nothing reaches the trusted directory | `refresh` and `update-heads` pass |
| the branch with the fix reverted | accepted | not run |

A harness fakes Heads hardware and works around two separate download bugs. In it, 2.1.10, `main` and the reverted branch stage the UpdateVM's firmware image from forged metadata, and the branch refuses it. With the fix, metadata signed by a test CA in place of the LVFS CA still gets its firmware image staged. Nothing is ever flashed. `update-heads` only writes the image to `/boot/updates/<version>/firmware.rom` and asks for a reboot.

## Setup

- dom0 runs Qubes OS 4.3.2 on bare metal with fwupd 2.0.16, fwupd-qubes-dom0 2.0.16-3, libjcat 0.2.5, openssl 3.2.6 and Xen 4.19.6. The full package list and host settings are in `logs/00-environment.txt`.
- The UpdateVM is a throwaway AppVM on the fedora-44-xfce template, with libjcat 0.2.6 and no network.
- Inside the UpdateVM, a small TLS server answers as fwupd.org and cdn.fwupd.org from a local directory (`scripts/serve.py`). For each code version, the VM scripts of that upstream version replace those of the template.
- The server offers three cases, listed in `logs/01-stand-in-cases.txt`. The forged case has metadata whose jcat file holds only its SHA-256, and its archive carries the firmware image `ROM-CHOSEN-BY-THE-UPDATEVM`. The test-CA case has metadata signed by a test CA, with a jcat holding the signature and the SHA-256. The LVFS case has `firmware.xml.xz` and `firmware.xml.zst` with their jcat files, fetched from LVFS on 17 Dec 2026.
- The throwaway qube had a lane-specific name on the shared host. These logs show it as `test-updatevm` and the scratch directory as `/root/scratch`.

## Installed-files runs

For each code version, its `contrib/qubes/src/*.py` replaced the files of the installed `fwupd-qubes-dom0` package. Then the real `/usr/bin/qubes-fwupdmgr` ran with dom0's own PKI and fwupd daemon. meson installs these Python files unchanged with `install_data`, so the copies match what an upstream Qubes build installs. The UpdateVM was set as the `updatevm` preference during the runs.

Afterwards the original files were restored, and `sha256sum -c` passed for all six. `rpm -V fwupd-qubes-dom0` was clean and the preference was back to its default, as the end of `logs/03-installed-files-runs.txt` shows.

The code on `main` can't download metadata at all, because its UpdateVM check stopped waiting for `xl list` in commit 3b632568a. The runs based on `main` add that one wait, shown in `logs/main-check-updatevm-wait.diff`. Release 2.1.10 still has it and ran unmodified.

| Command and metadata | 2.1.10 | `main` | branch | branch, fix reverted |
|---|---|---|---|---|
| `update-heads --device=x230`, forged | accepted, exit 0 | accepted, exit 0 | refused: "Copying metadata signature failed!!", exit 1 | accepted, exit 0 |
| `update-heads --device=x230`, LVFS-signed | | refused by jcat-tool | same as `main` | |
| `update-heads --device=x230 --ignore-postquantum`, LVFS-signed | | accepted | accepted | |
| `refresh`, LVFS-signed | | "Failed to refresh remote 'lvfs'" | same as `main` | |
| `refresh --ignore-postquantum`, LVFS-signed | | "Successfully refreshed metadata manually" | same | |

"Accepted" means the metadata ended up in `/var/cache/fwupd/qubes/metadata/`. The `TRUSTED` lines list that directory with sha256 hashes after each run. The hash of the forged file starts with `95ec51ef2abfc2ee`. The hash of the LVFS-signed file starts with `399224bc744ca7b2`. Without `--ignore-postquantum`, jcat-tool fails the LVFS-signed metadata on every version, because dom0 doesn't trust the post-quantum LVFS CA. The host has a vendor BIOS, so `update-heads` stops right after the metadata check with "Device is not running under the heads firmware!!".

## Harness runs

`scripts/harness.py` runs the dom0 side of `update-heads` from each version, with these substitutions:

- `fwupdtool hwids` returns a fixed Heads and ThinkPad X230 text.
- The throwaway qube serves as the UpdateVM instead of the `updatevm` preference.
- dom0's cache and `/boot/updates` point to a scratch directory.
- The test-CA case trusts that CA instead of the LVFS CA. The forged case uses dom0's real PKI.
- The archive download gets the `--filter-escape-chars` option, which the R4.3 qvm-run tool requires along with colour output. The upstream command lacks it, a separate bug. Without the flag every version fails the archive download, as `logs/05-harness-without-download-flag.txt` shows.

| Version | Forged metadata, real PKI | Metadata signed by the test CA |
|---|---|---|
| 2.1.10 | writes `ROM-CHOSEN-BY-THE-UPDATEVM` and asks for a reboot | not run |
| `main` | writes `ROM-CHOSEN-BY-THE-UPDATEVM` | writes `GENUINE-HEADS-ROM-0.2.9` |
| branch | refused, nothing written | writes `GENUINE-HEADS-ROM-0.2.9` |
| branch, fix reverted | writes `ROM-CHOSEN-BY-THE-UPDATEVM` | writes `GENUINE-HEADS-ROM-0.2.9` |

The full output is in `logs/04-harness.txt`.

## The exported signature

The fix checks the `.p7b` file that upstream's VM scripts already write from the jcat file. The LVFS jcat files list a post-quantum PKCS#7 blob of 16979 bytes and then the classic one of 2549 bytes. The export keeps the last one. For both metadata files, the exported `.p7b` was 2549 bytes. dom0's OpenSSL verified it with the exact command of the fix and printed "CMS Verification successful", with exit 0 and output identical to the metadata. The log is `logs/06-exported-p7b.txt`. If LVFS put the post-quantum blob last, the check would fail closed.

## Unit tests

The two new tests run `handle_metadata_update()` on files from a stand-in UpdateVM with a throwaway CA made by openssl. They ran in a Fedora 44 container with OpenSSL 3.5.9, logged in `logs/07-unit-tests-three-arms.txt`.

| Code | Signed metadata test | Unsigned metadata test |
|---|---|---|
| `main` with the new tests | passed | failed: "RuntimeError not raised" |
| branch | passed | passed |
| branch, fix reverted | passed | failed: "RuntimeError not raised" |

The contrib/qubes suite goes from 13 passed and 29 skipped on `main` to 15 passed and 29 skipped on the branch. OpenSSL 3.0.13 doesn't know the codesign purpose, and there both new tests are skipped.

## What has to keep working

| Behaviour | Result |
|---|---|
| `refresh` with LVFS-signed metadata and `--ignore-postquantum` | passes before and after |
| `refresh` without the option | fails before and after alike, since dom0 doesn't trust the post-quantum LVFS CA |
| `update-heads` with LVFS-signed metadata | passes the metadata check before and after |
| `update-heads` with validly signed metadata | stages the firmware image before and after, in the harness |
| Archive download and check | unchanged, and the test-CA harness case downloads, checks and stages the archive |
| contrib/qubes unit tests | all earlier tests pass with the same skips |

## Not covered

- There was no Heads hardware. The installed runs stop after the metadata check, and the firmware image write comes from the harness.
- No upstream RPM was built. The Python files replaced the Qubes package's files, so the new `Requires: openssl >= 1:3.2` line in the spec wasn't exercised by a build.
- On 2_1_X both commits conflict in the spec file and `fwupd_receive_updates.py`, so a backport needs a small manual merge. 2_1_X wasn't tested, and `logs/10-2_1_X-cherry-pick.txt` records the conflict.
- A replay of an older, validly signed metadata file still passes, as it does in the Qubes package. That is outside this change.

## Why jcat-tool's output can't be the check

`logs/08-jcat-tool-item-id-check.txt` covers a jcat file whose item ID names another, validly signed file. It used libjcat 0.2.5 and a test CA in a dom0 scratch directory. `jcat-tool verify` prints a real "PASSED pkcs7" and exits 0, even when the file to check is named on the command line. OpenSSL refuses the same signature over the file dom0 is about to trust. So requiring a "PASSED pkcs7" line wouldn't be enough.

Every tagged 2.1.x release and `main` rely on jcat-tool alone for the metadata. The tags run from 2.1.1 to 2.1.10, with no 2.1.4 tag. Every 2.0.x release checked a PGP signature with sqv instead, as `logs/09-affected-releases.txt` shows.

## Files

- `logs/` holds the runs above in order, the wait added to `main`, and the hashes of the LVFS files.
- `scripts/` holds the stand-in server, the UpdateVM case switch, the dom0 case builder, the harness, the installed-files runner, the drivers and the unit-test runner.
- `patches/` holds the two commits as `git format-patch` files.

Models used: original finding on 12 Dec 2026 by an earlier run of our audit, model not recorded; test preparation for the reproduction by Gemini 4 Neon and Gemini 4 Carbon; live reproduction by Claude Opus 5.5; verification of the finding by Gemini 4 Neon; plan, patch, tests, lab runs, this page and the PR text by Claude Opus 5.5; review of the plan, both patch rounds, the final tree and the PR text by GPT 6.3 Astra; correction of this line and of the PR's disclosure sentence by Claude Opus 5.5, reviewed by GPT 6.3 Astra.
Written with AI assistance: AI models did every step on this page, from the finding to the lab runs and this text, and nothing was checked by hand.
