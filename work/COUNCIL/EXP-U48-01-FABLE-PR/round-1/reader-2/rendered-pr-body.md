dom0 accepts firmware metadata from the UpdateVM without a valid signature, as long as the jcat file lists a matching checksum. This affects every 2.1.x release and `main`. The Qubes OS R4.3 packages carry their own check, so they aren't affected.

Security grounds: Qubes OS treats the UpdateVM as untrusted, and a compromised UpdateVM controls the metadata, the jcat file and the archive the metadata names. dom0 takes that metadata as verified, and `qubes-fwupdmgr update-heads` uses it to stage the firmware image from that archive in `/boot/updates/<version>/` and ask for a reboot. Nothing is flashed, and only the experimental `update-heads` command uses the metadata this way. Forged metadata with a checksum-only jcat file reached dom0's trusted metadata directory. A harness staged the forged image.

`jcat-tool verify` exits 0 when none of the listed blobs fails, and it picks the file to check by the item ID. The daemon requires a signature but never sees this metadata. So dom0 now also checks the detached PKCS#7 signature that the UpdateVM already exports. OpenSSL verifies it over the exact metadata file against the LVFS CA, as the [Qubes OS package](https://github.com/QubesOS/qubes-fwupd/blob/main/0011-qubes-replace-PGP-with-PKCS-7-verification.patch) does. The jcat-tool check stays.

[collapsed: Testing and verification]

[collapsed: Before: 2.1.10, forged metadata]

[collapsed: After: this branch, same forged metadata]

[collapsed: Regression: genuine LVFS metadata, this branch]

[collapsed: Harness: firmware image staged from forged metadata]

[collapsed: Unit tests]

Type of pull request:

- [ ] New plugin (Please include [new plugin checklist](https://github.com/fwupd/fwupd/wiki/New-plugin-checklist))
- [x] Code fix
- [ ] Feature
- [ ] Documentation

Written with AI assistance: Claude Opus 5.5 found the bug, wrote the patch, the tests and this text and ran the tests on a bare-metal Qubes OS 4.3.2 system, Gemini 4 Neon verified the finding, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
