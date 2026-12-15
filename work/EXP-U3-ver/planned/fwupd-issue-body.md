The Qubes wrapper's dom0-side metadata check passes for a `.jcat` that has no signature at all. `_jcat_verification()` in `contrib/qubes/src/fwupd_receive_updates.py` treats `jcat-tool verify` exit 0 as "verified". `jcat-tool verify` checks whatever blobs the file happens to contain and never requires a signature. A compromised UpdateVM can therefore send forged metadata with a `.jcat` holding only its SHA-256, and dom0 moves it into the trusted metadata directory.

With libjcat 0.2.6 (Fedora 44) the same check also accepts a `.jcat` whose only PKCS#7 blob belongs to another, genuinely signed file: a second item whose `Id` is a relative path to that file, or a single item with that `Id` and `AliasIds: ["firmware.xml.zst"]`. Those print a real `PASSED pkcs7: ... LVFS CA` line, so the `--ignore-postquantum` path accepts them too. On the same machine, the genuine LVFS metadata (downloaded 12 Dec 2026) is rejected, with or without `--ignore-postquantum`: the PQ blob fails with `[-50]`, and the workaround only skips `[-89]`.

Checked on `main` (`0d72377836`) with the function run unmodified. Only the PKI path is redirected and `clean_cache` / `create_dirs` are stubbed.

| `.jcat` sent with forged `firmware.xml.zst` | `jcat-tool verify` (libjcat 0.2.6) | `_jcat_verification()` |
|---|---|---|
| only a SHA-256 of the forged file | exit 0, `PASSED sha256: OK` | accepted |
| genuine LVFS `.jcat` | exit 1 | rejected |
| SHA-256 item + item `../genuine/firmware.xml.zst` with the LVFS PKCS#7 blob | exit 0, `PASSED pkcs7: O=Linux Vendor Firmware Project,CN=LVFS CA` | accepted |
| one item `Id: ../genuine/firmware.xml.zst`, `AliasIds: [firmware.xml.zst]`, LVFS PKCS#7 blob | exit 0, same line | accepted |
| genuine file + genuine `.jcat` | exit 1 (PQ blob `[-50]`) | **rejected** |

Impact is limited. `qubes-fwupdmgr refresh` then hands the files to the daemon, which requires both a checksum and a signature, so forged metadata is still refused there. The dom0 check is meant to be the first layer, though, and it currently adds nothing. The experimental `update-heads` path parses the metadata in dom0 without the daemon's check; I didn't test that path.

Qubes OS doesn't ship this code yet. R4.3.2 uses fwupd 2.0.16 with `QubesOS/qubes-fwupd` patch `0011-qubes-replace-PGP-with-PKCS-7-verification.patch`. That patch fetches a detached `.p7b` and checks it against the exact file bytes with `openssl cms -verify ... -CAfile LVFS-CA.pem -purpose codesign`, then compares the verified output with the file. On the same inputs it accepts the genuine metadata and rejects every forged variant. Taking that approach here, or making the wrapper require a PKCS#7 result for exactly the file it received, would close this before Qubes moves to 2.1.x.

Reproducer, logs and versions (Fedora 44 libjcat 0.2.6, Fedora 41 libjcat 0.2.5): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4754696e71b3ba5574576f3480376e53dcda521c/proofs/fwupd__fwupd__contrib-qubes-jcat-unsigned/README.md. `scripts/jcat_e2e.sh` there downloads the inputs, builds every variant and runs the checks.

<details><summary>Fedora 44 run (libjcat 0.2.6-1.fc44, gnutls 3.8.14-1.fc44)</summary>

```
host= boot_id=f5499e3c-8777-430a-b19c-e05bdad32330 os=Fedora Linux 44 (Container Image) libjcat-0.2.6-1.fc44.x86_64 openssl-3.5.9-1.fc44.x86_64 python3-3.14.10-2.fc44.x86_64 
jcat-tool: libjcat 0.2.6 
4af857d62cea669ddb157881e03985544d0c7656eab4080df5791d3b9af71333  fwupd_receive_updates.py
66e98587db3ef597d7fec59b9d70dd37da1b4c5dd2dce15cd4ab91bd90be0a23  r432_fwupd_receive_updates.py
a140d047f7763e5a3a2646898752c79a4db7f071451e0fcc98c2cfce37b0c814  pki/LVFS-CA-2025PQ.pem
6b46718d04424994c07a2b158680b47c354c019d62cfaeec6745c8753c3b1321  pki/LVFS-CA.pem
total 1980
-rw-r--r-- 1 root root 2009085 Dec 12 17:11 firmware.xml.zst
-rw-r--r-- 1 root root   15055 Dec 12 17:11 firmware.xml.zst.jcat
genuine jcat: gzip member 15047 bytes, trailing 8 bytes
genuine jcat items: [('firmware-09266-stable.xml.zst', [4, 1, 3, 3])]
sig1.p7b openssl vs LVFS-CA.pem: CMS Verification failure
sig2.p7b openssl vs LVFS-CA.pem: CMS Verification successful
classic LVFS-CA pkcs7 blob: sig2.p7b

### 1. raw jcat-tool verify (the exact command upstream main runs), exit status
[genuine] exit=1 :: PASSED sha1: OK;PASSED sha256: OK;FAILED pkcs7: failed to verify data for CN=LVFS CA 2025PQ,O=Linux Vendor Firmware Project: The request is invalid. [-50];PASSED pkcs7: O=Linux Vendor Firmware Project,CN=LVFS CA;FAILED: Validation failed;
[B] exit=0 :: PASSED sha256: OK;
[C] exit=1 :: FAILED sha1: failed to verify data, expected 94f143f2b1e9efb8508c6d283b00dff0348e82b9 and got 74aafb73c7e6499a08e3eb205c1fb7c67f1e162c;FAILED sha256: failed to verify data, expected 2b2eb7f12261e17e7daf35f464f93864055180fbc029e9e4effffe7737a13e29 and got ee99a2b1411458c213512b3741c69ce367b6f96e419ffbcaa0ac86e815d27204;FAILED pkcs7: failed to verify data for CN=LVFS CA 2025PQ,O=Linux Vendor Firmware Project: The request is invalid. [-50];FAILED pkcs7: failed to verify data for O=Linux Vendor Firmware Project,CN=LVFS CA: Public key signature verification has failed. [-89];FAILED: Validation failed;
[D] exit=0 :: PASSED sha256: OK;PASSED pkcs7: O=Linux Vendor Firmware Project,CN=LVFS CA;
[E] exit=0 :: PASSED pkcs7: O=Linux Vendor Firmware Project,CN=LVFS CA;

### 2. upstream fwupd main (0d72377836) contrib/qubes _jcat_verification(), unmodified, ignore_postquantum False/True
[genuine pq=0] RESULT: REJECTED jcat-tool: Verification failed
[genuine pq=1] RESULT: REJECTED jcat-tool: Verification failed
[B pq=0] RESULT: ACCEPTED
[B pq=1] RESULT: ACCEPTED
[C pq=0] RESULT: REJECTED jcat-tool: Verification failed
[C pq=1] RESULT: REJECTED jcat-tool: Verification failed
[D pq=0] RESULT: ACCEPTED
[D pq=1] RESULT: ACCEPTED
[E pq=0] RESULT: ACCEPTED
[E pq=1] RESULT: ACCEPTED

### 3. Qubes R4.3.2 shipped check (fwupd-qubes-dom0-2.0.16-3, patch 0011) _p7b_verification() on what an UpdateVM can send in that protocol
[genuine LVFS file + genuine LVFS p7b] RESULT: ACCEPTED
[forged file + genuine LVFS p7b] RESULT: REJECTED PKCS#7: Verification failed: b'CMS Verification failure\n0083BBFE8E7B0000:error:1700009E:CMS routine
[forged file + p7b from a self-made 'LVFS CA'] RESULT: REJECTED PKCS#7: Verification failed: b'CMS Verification failure\n00737641AB7A0000:error:17000064:CMS routine

### crypto policy: DEFAULT gnutls: gnutls-3.8.14-1.fc44.x86_64
container host: build-host boot_id=f5499e3c-8777-430a-b19c-e05bdad32330
```

</details>

Written with AI assistance.
