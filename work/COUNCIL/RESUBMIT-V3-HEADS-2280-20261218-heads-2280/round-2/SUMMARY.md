# Council RESUBMIT-V3-HEADS-2280-20261218-heads-2280, round 2 (prose, linuxboot/heads), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-HEADS-2280-20261218-heads-2280/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "inside the Heads initrd. It happens once the user selects" WITH "in the Heads initrd when the user selects"
- REPLACE "with that stick attached, which is a normal step when installing an OS." WITH "with that stick attached, a normal step when installing an OS."
- REPLACE "A validly signed ISO does the same after being renamed, because the detached signature covers the file content and not the file name." WITH "A validly signed ISO does the same after renaming because the detached signature covers the contents, not the file name."
- REPLACE "Heads treats boot media as untrusted, but these commands cross that boundary and run in the firmware's own environment, before" WITH "Heads treats boot media as untrusted, yet commands from it run in the firmware's own environment before"
- REPLACE "QEMU tests showed that a menu title in the stick's boot config ran a command as root." WITH "In QEMU, a menu title in the stick's boot config ran a command as root."
- REPLACE "An initramfs entry in an ISO replaced `/bin/lock_chip.sh` during extraction, which needs the user to confirm booting an unsigned ISO." WITH "An ISO initramfs entry replaced `/bin/lock_chip.sh` during extraction. This requires user approval to boot an unsigned ISO."
- REPLACE "Draft PR #2295 by tlaurion, the Heads maintainer, is the fix in progress." WITH "Heads maintainer tlaurion is working on a fix in draft PR #2295."
- REPLACE "The QEMU results in this issue cover the two RFC patches below, not #2295." WITH "The QEMU results cover the two RFC patches below, not #2295."

### Reader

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
