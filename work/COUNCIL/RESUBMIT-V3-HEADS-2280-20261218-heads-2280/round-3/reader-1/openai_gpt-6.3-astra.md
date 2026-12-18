1. This reports three ways Heads mishandles untrusted USB boot media before handing control to the OS. Two reference patches address command execution, unsafe initramfs extraction and unsigned ISO boot under Restricted Boot. The maintainer’s draft PR #2295 is separate and hasn’t been tested here.

2. Anyone who selects “Boot from USB” with an attacker-prepared stick can have commands run as root in Heads before flash locking and TPM finalization. Even a correctly signed ISO can trigger this through its filename. An unsigned ISO can also overwrite Heads’ flash-locking script if the user approves the boot, which Restricted Boot still allows.

3. The first patch treats boot configuration values and filenames as literal data rather than shell expressions. The second checks archive paths both in the extraction script and in BusyBox, and refuses unsigned ISOs under Restricted Boot.

4. The ISO signature protects the contents but not the filename, so signature verification alone cannot make shell evaluation safe. The bundled BusyBox lacks its own path protection. The text doesn’t explain why both archive checks are necessary or why the Restricted Boot fix belongs in the same patch.

5. I’d check which fixes #2295 already covers and run the same tests against that branch. I’d also ask how the claim of byte-identical `kexec` arguments fits with the table showing changed quoting, and whether the cached GPG PIN was actually accessible in a tested configuration.

6. I’d have skimmed these sentences:

   > Stock and patched `qemu-coreboot-fbwhiptail-tpm2` ROMs built from `ca3541e7` (`Heads-v0.2.1-3340-gca3541e`) and booted in QEMU 8.2.2 with `swtpm` 0.7.3 (TPM 2.0) confirm all three problems below.

   > `kexec-parse-boot.sh:123`, `kexec-parse-bls.sh:53,59,81`, `kexec-boot.sh:195`, `_build_final_cmdline()` (`initrd/etc/functions.sh:3722-3723`) and `kexec-iso-init.sh:1021,1030` pass menu titles, kernel arguments, `default_kernelopts` or ISO file names from the media into `eval` or unescaped `sed`.

   > The same USB menu on both ROMs (1024x768 QEMU framebuffer).

   > They stay here as a reference.

   I’d also have skipped the serial console block on the first pass because the table already gives the results.

7. There’s no “Testing and verification” fold in this rendering. The test summary, comparison table, console excerpts and screenshots are already visible. I’d open Trace 3 to check the quoting discrepancy before merging.
