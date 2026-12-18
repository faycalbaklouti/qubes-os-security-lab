# fwupd `contrib/qubes`: dom0 metadata check accepts a `.jcat` with no signature

The Qubes wrapper of upstream fwupd copies the firmware metadata and its jcat file from the UpdateVM, and treats the metadata as "signed" when jcat-tool verify exits 0. The check runs in `_jcat_verification()` in `contrib/qubes/src/fwupd_receive_updates.py`. `jcat-tool verify` checks whatever blobs the file has and never requires a signature. A `.jcat` holding only a SHA-256 of a forged metadata file passes. With libjcat 0.2.6 (Fedora 44), two `.jcat` files that point the only signature at a different, genuinely signed file also pass. On the same machine the genuine LVFS metadata is rejected, even with `--ignore-postquantum`.

Qubes R4.3.2 does not ship this code. `fwupd-qubes-dom0-2.0.16-3.fc41` is built from `QubesOS/qubes-fwupd`, whose patch `0011-qubes-replace-PGP-with-PKCS-7-verification.patch` checks a detached `.p7b` against the exact file bytes with `openssl cms -verify`. That check rejects every forged input below.

The fwupd daemon still re-checks metadata on `qubes-fwupdmgr refresh` (`src/fu-engine.c` requires both a checksum and a signature). So for `refresh` the dom0 check is a defence layer that does nothing, not a bypass. The experimental `update-heads` path parses the metadata in dom0 without that second check. That path was not run here (no Heads machine).

The fix went to fwupd on 17 Dec 2026 as fwupd/fwupd#11617, which is open on 18 Dec. It makes dom0 require a PKCS#7 signature on the metadata. Its runs on bare-metal Qubes OS 4.3.2 are in [fwupd__fwupd__qubes-metadata-pkcs7](../fwupd__fwupd__qubes-metadata-pkcs7/README.md). A later record ran the `update-heads` path in dom0, with fixed Heads hardware IDs and a scratch folder in place of `/boot/updates`: [fwupd__fwupd__update-heads-e2e](../fwupd__fwupd__update-heads-e2e/README.md). No issue was filed because fwupd reserves its issue form for people.

## Result

Three checks used the same inputs: the unmodified upstream function from `fwupd/fwupd` `main` `0d72377836` (10 Dec 2026), the raw `jcat-tool verify` command it runs, and the shipped R4.3.2 function. Genuine metadata is LVFS `firmware.xml.zst` + `.jcat` downloaded on 12 Dec 2026. The trust directory has `LVFS-CA.pem` and `LVFS-CA-2025PQ.pem` from fwupd `main`.

| Input sent by the UpdateVM | upstream `main`, libjcat 0.2.6 (Fedora 44) | upstream `main`, libjcat 0.2.5 (Fedora 41) | R4.3.2 shipped (patch 0011) |
|---|---|---|---|
| genuine LVFS file + genuine `.jcat` | **REJECTED** (PQ blob fails with `[-50]`; `--ignore-postquantum` only skips `[-89]`) | **REJECTED** (classic blob fails under Fedora 41's default crypto policy) | ACCEPTED (genuine `.p7b`) |
| B: forged file + `.jcat` with only its SHA-256 | **ACCEPTED** | **ACCEPTED** | REJECTED (forged file + genuine `.p7b`) |
| C: forged file + genuine `.jcat` | REJECTED | REJECTED | REJECTED (forged file + `.p7b` from a self-made "LVFS CA") |
| D: B plus a second item `../genuine/firmware.xml.zst` carrying the genuine LVFS PKCS#7 blob | **ACCEPTED** | REJECTED | (no equivalent input) |
| E: one item, `Id` = `../genuine/firmware.xml.zst`, `AliasIds` = `firmware.xml.zst`, genuine PKCS#7 blob | **ACCEPTED** | REJECTED | (no equivalent input) |

Results are the same with `ignore_postquantum` False and True.

Key lines (`logs/log-91-jcat-fedora44.txt`):

```text
os=Fedora Linux 44 (Container Image) libjcat-0.2.6-1.fc44.x86_64
[B] exit=0 :: PASSED sha256: OK;
[D] exit=0 :: PASSED sha256: OK;PASSED pkcs7: O=Linux Vendor Firmware Project,CN=LVFS CA;
[E] exit=0 :: PASSED pkcs7: O=Linux Vendor Firmware Project,CN=LVFS CA;
[genuine pq=1] RESULT: REJECTED jcat-tool: Verification failed
[B pq=0] RESULT: ACCEPTED
[D pq=0] RESULT: ACCEPTED
[E pq=0] RESULT: ACCEPTED
[forged file + genuine LVFS p7b] RESULT: REJECTED PKCS#7: Verification failed: b'CMS Verification failure ...
```

In D and E the "PASSED pkcs7" line is real: it is the genuine LVFS signature, checked against the genuine file it names. In D only the attacker's SHA-256 covers the forged file. In E it is never read. In dom0 the second path would be the previously accepted metadata, e.g. `../../../metadata/firmware.xml.zst` relative to the untrusted temp dir.

## Environment

- [`logs/log-91-jcat-fedora44.txt`](logs/log-91-jcat-fedora44.txt): a Fedora 44 container (`registry.fedoraproject.org/fedora:44`) with libjcat 0.2.6-1.fc44, gnutls 3.8.14-1.fc44 and openssl 3.5.9-1.fc44, crypto policy DEFAULT.
- [`logs/log-90-jcat-fedora41.txt`](logs/log-90-jcat-fedora41.txt): a Fedora 41 VM with libjcat 0.2.5-1.fc41, gnutls 3.8.6-7.fc41 and openssl 3.2.2-9.fc41, crypto policy DEFAULT.

Code under test: `fwupd_receive_updates.py` from `fwupd/fwupd` `0d72377836` (sha256 `4af857d6...`), run unmodified except that `FWUPD_PKI` points at the test trust directory, `clean_cache()` is a no-op, and `qubes_fwupd_common` is stubbed. Shipped check: `/usr/share/qubes-fwupd/src/fwupd_receive_updates.py` from `fwupd-qubes-dom0-2.0.16-3.fc41.noarch.rpm` (r4.3 current, sha256 `66e98587...`), `FWUPD_PKI_P7B` pointed at the same `LVFS-CA.pem`.

`scripts/jcat_e2e.sh` reproduces everything: it downloads the inputs, builds B-F, and runs all three checks.

## Not covered

- A full Qubes dom0 running upstream fwupd 2.1.x `contrib/qubes` end to end with a compromised UpdateVM. Qubes doesn't ship it, and the daemon re-check would block `refresh` anyway.
- `update-heads`, which is experimental. There was no Heads machine. Its default metadata URL is `firmware.xml.xz`, and `_parse_metadata()` only handles `.xz` and `.gz`.
- Why Fedora 41's gnutls rejects the classic LVFS signature under the DEFAULT policy. With `GNUTLS_SYSTEM_PRIORITY_FILE=/dev/null` it passes (`logs/log-92-fedora41-gnutls-policy-note.txt`), and openssl accepts it under the same policy. It only explains why D and E fail on Fedora 41.

Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.

Written with AI assistance.
