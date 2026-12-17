# PLAN: EXP-U48-01-FABLE, fwupd/fwupd contrib/qubes metadata signature check

Author: Claude Opus 5.5 (writer gate: Fable unavailable at lane start). Base: fwupd/fwupd main c1774c693 (16 Dec 2026). Revised after council round 1 (council/round-1/RESPONSES.md).

## Problem
The upstream Qubes wrapper accepts firmware metadata from the UpdateVM without requiring a valid signature: dom0 trusts it when `jcat-tool verify` exits 0, which it also does for a .jcat holding only a SHA-256 of the file. Every tagged 2.1.x release (2.1.1 to 2.1.10) and main have this check; 2.0.x checked a PGP signature with sqv (raw/01-affected-releases.txt). `update-heads` parses that metadata itself, writes the firmware image from the archive it names to `/boot/updates/<version>/firmware.rom` in dom0 and asks for a reboot; nothing is flashed. The daemon, which requires a signature (`FU_JCAT_VERIFY_FLAG_REQUIRE_SIGNATURE`, src/fu-engine.c), never sees that metadata. Qubes OS R4.3's own package carries patch 0011 and isn't affected.

## Owner (C1.2)
1. Owner: `FwupdReceiveUpdates.handle_metadata_update()` in contrib/qubes/src/fwupd_receive_updates.py, the gate that moves UpdateVM files into dom0's trusted metadata dir; `_jcat_verification()` is its only check; `refresh` and `update-heads` both use it.
2. Existing helper: `_p7b_verification()` from QubesOS/qubes-fwupd patch 0011 (marmarek, July 2026): openssl CMS over the exact bytes, `-CAfile /etc/pki/fwupd-metadata/LVFS-CA.pem -purpose codesign`. Upstream's VM side still writes `<metadata>.p7b` with `jcat-tool export`; dom0 stopped reading it in 575b0f082.
3. Siblings: `handle_fw_update()` checks archives against the SHA-256 in the metadata after signature verification; unchanged.
4. Places this patch will change: `fwupd_receive_updates.py` (import, constant, method, third copy in the existing `with` block, call, docstring of `_jcat_verification()`), `contrib/fwupd.spec.in` (`Requires: openssl` for `qubes-dom0`, as Qubes' spec has); tests in `test/test_qubes_fwupdmgr.py`.

## Options
A. Add patch 0011's `_p7b_verification()` to `handle_metadata_update()` after the jcat check, copying the `.p7b` the VM already exports. `_jcat_verification()` and `--ignore-postquantum` stay. Qubes' package already requires openssl.
B. Replace jcat-tool with libjcat's `Jcat.Context.verify_item(..., REQUIRE_CHECKSUM | REQUIRE_SIGNATURE)` via GObject introspection over the exact bytes. Fewer lines, but a new runtime dependency on the Jcat typelib, it orphans `--ignore-postquantum` (May 2026, fwupd#10268), and fwupd merged libjcat into itself in April 2026 (ce55a6b61).
C. Make `heads_update()` call `refresh_metadata()` so the daemon verifies first. 1-3 lines, but it fixes a caller, not the gate, needs the `lvfs` remote enabled, refreshes the daemon as a side effect and hands it unchecked data.
D. Require a `PASSED pkcs7` line in jcat-tool output. Rejected: jcat-tool finds the file to check by the item's ID or alias, so an item ID of `../../trusted/firmware.xml.xz` with that older file's genuine signature prints a real `PASSED pkcs7` and exits 0, even with the source named; openssl refuses the same signature over the file dom0 would trust (raw/00-design-check-jcat-item-id.txt).

## Maintainers' preference (evidence)
- marmarek: the wrapper "does its own signature check, and discards anything that it didn't check" (fwupd#8821, 2025-05-22); "It isn't really 'instead', it's more 'add extra pre-verification _too_'" (fwupd#8821, 2026-03-02); chose "Use openssl command" (qubes-issues#10869, 2026-07-02) and shipped patch 0011; prefers skipping a signature to ignoring an error (fwupd#10268, discussion_r3209255504).
- hughsie: "I don't think the solution to 'we don't trust your crypto' should be 'we're doing to do our own crypto instead'" (fwupd#8821, 2026-03-02); "Okay, I guess that's fine" to the wrapper's own check (2025-05-22); "Ideologically this looks fine for me" on the jcat-tool workaround (fwupd#10268).
- Decision (round 1, critic agreed conditionally): A. The jcat check stays, so openssl comes "too", not "instead". It follows the downstream maintainer's documented choice, so Qubes could drop the corresponding verification changes when it rebases. The shorter alternatives considered here don't bind a signature to the bytes that become trusted.

## Leaves out
Rebuilding the jcat from verified parts, the VM side, `--ignore-postquantum`, replay of an older signed file, the stale `sequoia-sqv` Requires, and the separate `_check_updatevm()` bug on main (tracker only).

## Compatibility
LVFS stable and testing jcats (17 Dec) list sha1, sha256, a post-quantum PKCS#7 blob, then the classic one; the VM's export keeps the last, so `<metadata>.p7b` is the classic signature dom0's openssl 3.2 can check. `-purpose codesign` needs OpenSSL 3.2 or later (3.0.13 refuses it; R4.3 dom0 has 3.2.6). If LVFS put the post-quantum blob last, refresh would stop with a verification error (fails closed), as the Qubes package does today.

## Commits and tests
Fix commit `qubes: Require a valid PKCS#7 signature on downloaded metadata`, body with the reason, author faycalbaklouti, unsigned (fwupd has no DCO or signing rule). Tests in their own commit, in `TestQubesFwupdmgr`, through `handle_metadata_update()`: UpdateVM files in a temp dir read by a stand-in for `qvm-run ... cat`, temp dom0 dirs, `_jcat_verification()` passing as it does for a checksum-only jcat, a test CA from openssl. Signed metadata lands in the trusted dir; missing `.p7b`, signature of other bytes, and another CA raise and don't land. `FWUPD_PKI_P7B` patched with `create=True`, so the base fails on the assertion. Three arms recorded; ruff v0.16.10 check and format; suite on base and branch in dom0 and a Fedora 44 container, ran and skipped counts recorded.

## End-to-end proof (perf3bm, Qubes OS 4.3.2 dom0, KSM off, throwaway UpdateVM without network)
(a) Installed files under `/root/e2e/LOCK`: upstream `src/*.py` over the installed `fwupd-qubes-dom0` files (hashes, restored, `rpm -V` clean), real `/usr/bin/qubes-fwupdmgr`, real PKI and daemon, UpdateVM set as `qubes-prefs updatevm` (restored), upstream VM scripts bind-mounted in the UpdateVM, fwupd.org and cdn.fwupd.org served there by a stand-in. Arms: 2.1.10 unmodified, main stock, patched, reverted (main arms add the missing wait in `_check_updatevm()`). Cases: forged metadata with a SHA-256-only .jcat (observable: does it land in `/var/cache/fwupd/qubes/metadata/`); genuine LVFS files: `refresh` with and without `--ignore-postquantum`, `update-heads`. (b) Harness runs, reported separately with substitutions (Heads hwids text, scratch cache and `/boot/updates`, test CA for the success case): firmware image write by stock and reverted, refusal by patched, success path with a valid signature.
