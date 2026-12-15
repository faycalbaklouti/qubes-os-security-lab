# EXP-U3 finding 02 (upstream fwupd only, not in R4.3.2): `contrib/qubes` dom0 metadata check accepts an unsigned `.jcat`

**Kind / priority (proposed, needs the separate priority judge):** `[bug:low]` for upstream fwupd. Qubes R4.3.2 is **not affected**.
**Component:** upstream `fwupd/fwupd` `contrib/qubes/src/fwupd_receive_updates.py`, `_jcat_verification()`, since commit `575b0f082` ("Drop support for GPG signing of metadata and firmware", 24 Feb 2026), in releases 2.1.1 to 2.1.10 and `main` `0d72377` (11 Dec 2026).
**Not affected:** R4.3.2 dom0 `fwupd-qubes-dom0-2.0.16-3.fc41` and current-testing `2.0.16-4`. Qubes builds from `QubesOS/qubes-fwupd`, whose patch `0011-qubes-replace-PGP-with-PKCS-7-verification.patch` checks the detached `.p7b` with `openssl cms -verify -content <file>` instead.

## What breaks

In upstream fwupd 2.1.x the dom0 side copies `<metadata>` and `<metadata>.jcat` from the UpdateVM and accepts them if `jcat-tool verify <jcat> --public-keys /etc/pki/fwupd` exits 0. `jcat-tool verify` checks every blob that is present and exits 0 when none of them fails. It never requires a signature. So a compromised UpdateVM can make dom0 accept arbitrary metadata as "verified":

| Variant | `.jcat` sent by the UpdateVM | Upstream check |
|---|---|---|
| B | one item for the forged file with only a SHA-256 blob | ACCEPTED |
| D | B plus a second item whose `Id` is a relative path to a genuine LVFS-signed file (in dom0, the previously accepted `../../../metadata/firmware.xml.zst`; in the harness `../genuine/firmware.xml.zst`) with the genuine LVFS PKCS#7 blob | ACCEPTED (prints a real `PASSED pkcs7: ... LVFS CA` line) |
| E | one item, `Id` = path to a genuine LVFS-signed file, `AliasIds` = the forged file name | ACCEPTED (forged file is never read) |
| C (control) | genuine `.jcat`, forged file | REJECTED |

D and E also defeat the `ignore_postquantum` path, which only looks for `PASSED sha256` and `PASSED pkcs7` lines. Restricting `jcat-tool verify` to one item ID does not help either, because `jcat_file_get_item_by_id()` also matches `AliasIds` (variant E).

## Impact bound

`qubes-fwupdmgr refresh`: the daemon re-verifies with `JCAT_VERIFY_FLAG_REQUIRE_SIGNATURE | JCAT_VERIFY_FLAG_REQUIRE_CHECKSUM` (`src/fu-engine.c` `fu_engine_update_metadata_bytes`), so forged metadata is still rejected there. The dom0-side check is a defence layer that does nothing.

`qubes-fwupdmgr update-heads` (experimental, only on machines running Heads): the metadata is parsed directly (`xzcat` + ElementTree) with no daemon check. The UpdateVM then picks the Heads update URL and SHA-256, and dom0 extracts the attacker's `firmware.rom` with `gcab` into `/boot/updates/<version>/`. Not demonstrated end to end: no Heads machine in the lab, and Heads' own flashing prompt was not tested.

## Evidence

Real libjcat 0.2.5 binary on the real R4.3.2 dom0 (`perf3bm`, `poc/dom0-perf3bm-output.txt`): `jcat-tool verify` exits 0 for a `.jcat` with only a SHA-256 blob, and also with `--kind pkcs7` and zero matching blobs.

Upstream `_jcat_verification()` (copied unmodified from fwupd `main`, `poc/upstream-main-fwupd_receive_updates.py`) driven against an unpatched libjcat 0.2.5 build (`aws2`, `poc/jcat_test.sh`, `poc/jcat_test2.sh`, outputs `poc/aws2-out.txt`, `poc/aws2-out2.txt`).

Same forged inputs against the shipped R4.3.2 check on the real dom0 (`poc/dom0_p7b.sh`): genuine accepted, forged rejected by `openssl cms`.

## Fix

The general fix already exists and ships in Qubes: verify the detached PKCS#7 against the exact file bytes (Qubes patch 0011, `patch/0011-qubes-replace-PGP-with-PKCS-7-verification.patch`, written for 2.0.16 by the Qubes maintainer). Upstream fwupd should take that approach instead of `jcat-tool verify` exit codes. When Qubes rebases onto fwupd 2.1.x, it must keep 0011 or an equivalent check. A port to fwupd `main` (with the `--ignore-postquantum` plumbing) was not written or tested in this lane.

## Duplicate check

Tracker: `DOM0-BOM-06` covers size limits and parser differentials of the shipped 0011 code, `DOM0-BOM-04` covers Heads anti-rollback and `--whonix`. Neither covers jcat-tool accepting unsigned input. A web search of fwupd issues and PRs (including PR #10268, the PQ workaround) found no report of this.
