1. Heads can execute commands from untrusted USB media as root before it locks the flash or finalizes the TPM state. The report also covers unsafe initramfs extraction and an unsigned ISO boot option under Restricted Boot. It provides two tested reference patches, separate from draft PR #2295.

2. Anyone installing an OS from a USB stick prepared by someone else is affected. Even a correctly signed ISO can trigger command execution through its filename. A malicious initramfs can overwrite the flash-locking script, and Restricted Boot users can still approve an unsigned ISO.

3. The first patch treats boot configuration values and filenames as literal data. The second hardens archive extraction and rejects unsigned ISOs when Restricted Boot is enabled.

4. ISO signatures authenticate the contents but leave filenames untrusted. Heads needs to handle both safely before handing control to the OS. The extraction fixes address both the unpacking script and BusyBox itself. Why both layers are necessary isn't stated.

5. I'd check whether #2295 covers all three problems, whether archive extraction stays confined when symlinks are involved, and whether the quoting changes preserve existing boot entries. I'd also ask how the reported byte-identical `kexec` arguments square with the table showing that quotes are now preserved.

6. I skimmed or would have skipped these sentences:

   > Stock and patched `qemu-coreboot-fbwhiptail-tpm2` ROMs built from `ca3541e7` (`Heads-v0.2.1-3340-gca3541e`) and booted in QEMU 8.2.2 with `swtpm` 0.7.3 (TPM 2.0) confirm all three problems below.

   > `kexec-parse-boot.sh:123`, `kexec-parse-bls.sh:53,59,81`, `kexec-boot.sh:195`, `_build_final_cmdline()` (`initrd/etc/functions.sh:3722-3723`) and `kexec-iso-init.sh:1021,1030` pass menu titles, kernel arguments, `default_kernelopts` or ISO file names from the media into `eval` or unescaped `sed`.

   > They stay here as a reference.

7. There is no collapsed “Testing and verification” section. The visible table already gives me the main results. I'd open Trace 2 to check the extraction and Restricted Boot behavior, and Trace 3 to understand the quoting discrepancy.
