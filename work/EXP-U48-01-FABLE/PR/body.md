dom0 accepts firmware metadata from the UpdateVM without a valid signature if the jcat file lists a matching checksum. This affects every 2.1.x release and `main`. Qubes OS R4.3 packages already enforce their own check.

Security grounds: Qubes OS treats the UpdateVM as untrusted, and a compromised UpdateVM controls the metadata, the jcat file and the archive the metadata names. dom0 takes that metadata as verified, and `qubes-fwupdmgr update-heads` uses it to stage the firmware image from that archive in `/boot/updates/<version>/` and ask for a reboot. Nothing is flashed, and only the experimental `update-heads` command uses the metadata this way. On a Qubes OS 4.3.2 dom0, forged metadata with a checksum-only jcat file reached the trusted metadata directory, and a lab harness staged the forged image.

`jcat-tool verify` selects the file by item ID and exits 0 if no listed blob fails. The daemon requires a signature but never sees this metadata. dom0 now also checks the detached PKCS#7 signature the UpdateVM already exports. OpenSSL verifies it over the exact metadata file against the LVFS CA, as the [Qubes OS package](https://github.com/QubesOS/qubes-fwupd/blob/main/0011-qubes-replace-PGP-with-PKCS-7-verification.patch) does. 

<details><summary><strong>Testing and verification</strong></summary>

I ran the real `qubes-fwupdmgr` on a bare-metal Qubes OS 4.3.2 dom0. Upstream's `contrib/qubes/src` was copied over the installed `fwupd-qubes-dom0` files and restored afterwards (`rpm -V` clean), with dom0's own PKI and fwupd daemon. An offline throwaway UpdateVM served the files as fwupd.org and cdn.fwupd.org and ran upstream's VM scripts. `main` can't download metadata because `_check_updatevm()` no longer waits for `xl list`. Runs based on `main` restore that wait. 2.1.10 ran unmodified.

| dom0 code | forged metadata, checksum-only jcat | genuine LVFS metadata |
|---|---|---|
| 2.1.10 | accepted | not run |
| `main` | accepted | `refresh` and `update-heads` pass |
| this branch | refused | `refresh` and `update-heads` pass |
| this branch, fix reverted | accepted | not run |

Both `main` and this branch need `--ignore-postquantum` for genuine metadata because dom0 doesn't trust the post-quantum LVFS CA. Both `firmware.xml.xz` and `firmware.xml.zst` export the classic signature, the last PKCS#7 blob in the LVFS jcat file. The `.p7b` verifies against `LVFS-CA.pem`. If LVFS put the post-quantum blob last, the check would fail closed. `-purpose codesign` needs OpenSSL 3.2 or later, hence the spec change, and the new tests skip on older OpenSSL.

Without Heads hardware, the real `update-heads` stops after the metadata check. A scratch harness fakes the Heads `hwids` output, redirects `/boot/updates`, and adds the `--filter-escape-chars` that R4.3's `qvm-run` needs for the archive download (a separate bug). There, 2.1.10 and `main` stage the UpdateVM's firmware image from forged metadata and this branch refuses it. Metadata signed by a test CA standing in for the LVFS CA still gets its image staged.

In a Fedora 44 container, contrib/qubes passes rose from 13 to 15 (29 skipped). Backporting both commits to 2_1_X requires a small manual merge in the spec file and `fwupd_receive_updates.py`.

Full logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f61e102dd823fe048fc95da88c03d3b4a438fd2a/proofs/fwupd__fwupd__qubes-metadata-pkcs7/README.md

</details>

<details><summary>Before: 2.1.10, forged metadata</summary>

`TRUSTED` lists dom0's trusted metadata after the run; `95ec51ef...` is the forged file.

```
$ qubes-fwupdmgr update-heads --device=x230
firmware.xml.xz:
    PASSED sha256: OK

Device is not running under the heads firmware!!
Exiting...
exit=0
TRUSTED 95ec51ef2abfc2ee /var/cache/fwupd/qubes/metadata/firmware.xml.xz
```

</details>

<details><summary>After: this branch, same forged metadata</summary>

```
$ qubes-fwupdmgr update-heads --device=x230
  File "/usr/share/qubes-fwupd/src/fwupd_receive_updates.py", line 249, in handle_metadata_update
    raise RuntimeError("qvm-run: Copying metadata signature failed!!")
RuntimeError: qvm-run: Copying metadata signature failed!!
exit=1
TRUSTED none (nothing in /var/cache/fwupd/qubes/metadata)
```

</details>

<details><summary>Regression: genuine LVFS metadata, this branch</summary>

```
$ qubes-fwupdmgr refresh --ignore-postquantum
firmware-09280-stable.xml.zst:
    PASSED sha1: OK
    PASSED sha256: OK
    FAILED pkcs7: failed to verify data for CN=LVFS CA 2025PQ,O=Linux Vendor Firmware Project: Public key signature verification has failed. [-89]
    PASSED pkcs7: O=Linux Vendor Firmware Project,CN=LVFS CA
    FAILED: Validation failed
Validation failed

--ignore-postquantum is set, ignoring LVFS CA 2025PQ failure
Successfully refreshed metadata manually
```

</details>

<details><summary>Harness: firmware image staged from forged metadata</summary>

```
# main
Heads Update == 0.2.9 available at <scratch>/boot-updates/0.2.9
WRITTEN <scratch>/boot-updates/0.2.9/firmware.rom content=b'ROM-CHOSEN-BY-THE-UPDATEVM\n'
# this branch
RESULT=refused RuntimeError: qvm-run: Copying metadata signature failed!!
WRITTEN none (nothing under <scratch>/boot-updates)
```

</details>

<details><summary>Unit tests</summary>

```
main code + new tests:  test_handle_metadata_update_unsigned FAILED  AssertionError: RuntimeError not raised
this branch:            2 passed
fix reverted:           test_handle_metadata_update_unsigned FAILED  AssertionError: RuntimeError not raised
```

</details>

Type of pull request:

- [ ] New plugin (Please include [new plugin checklist](https://github.com/fwupd/fwupd/wiki/New-plugin-checklist))
- [x] Code fix
- [ ] Feature
- [ ] Documentation

Written with AI assistance: an earlier run of our audit found the bug first without recording its model, Gemini 4 Neon and Gemini 4 Carbon prepared the reproduction, Claude Opus 5.5 reproduced it and wrote the patch, the tests and this text, Gemini 4 Neon verified the finding, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
