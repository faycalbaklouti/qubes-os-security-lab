# Council RESUBMIT-V3-HEADS-2280-20261218-heads-2280, round 3 (prose, linuxboot/heads), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-HEADS-2280-20261218-heads-2280/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A validly signed ISO does the same after renaming because the detached signature covers the contents, not the file name." WITH "Renaming a validly signed ISO works too because the detached signature covers only its contents."
- REPLACE "Heads treats boot media as untrusted, yet commands from it cross that boundary and run in the firmware's own environment" WITH "Heads treats boot media as untrusted, yet commands from it run in the firmware's own environment"
- REPLACE "QEMU tests showed that a menu title in the stick's boot config ran a command as root." WITH "In QEMU, a menu title in the stick's boot config ran a command as root."
- REPLACE "Heads maintainer tlaurion is working on a fix in draft PR #2295." WITH "Heads maintainer tlaurion is fixing this in draft PR #2295."

### Reader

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
