# Council HEADS-2280-PTR-20261217, round 1 (issue, linuxboot/heads), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/HEADS-2280-PTR-20261217/round-1/cut-body.md` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE " for this issue"

### Reader

1. Heads can run commands from untrusted boot media as root before it finishes securing the boot environment. The report covers three problems: shell interpretation of boot entries, unsafe initramfs extraction and unsigned ISO boot under Restricted Boot. It includes two proposed patches and points to a separate maintainer fix in #2295.

2. Users who scan a crafted USB stick or boot a crafted ISO can have commands run inside the Heads initrd. Even a correctly signed ISO can trigger this after renaming. An ISO can also overwrite a live Heads script, and users with Restricted Boot enabled can still choose to boot an unsigned ISO.

3. The first patch treats boot entry fields and filenames as literal data. The second prevents archive entries from escaping the extraction directory and rejects unsigned ISOs under Restricted Boot.

4. The existing code interprets untrusted data as shell syntax, the bundled `cpio` lacks path protection, and the ISO boot path misses the Restricted Boot check. Why both the BusyBox patch and the separate archive header check are needed isn't stated.

5. I'd check which of the three problems #2295 already fixes and whether the proposed patches are still needed. I'd also want the apparent discrepancy between byte-identical `kexec` arguments and the corrected quotation marks explained. Does the regression comparison exclude that case?

6. I'd have skimmed these sentences:

   > Stock and patched `qemu-coreboot-fbwhiptail-tpm2` ROMs built from `ca3541e7` (`Heads-v0.2.1-3340-gca3541e`) and booted in QEMU 8.2.2 with `swtpm` 0.7.3 (TPM 2.0) confirm all three problems below.

   > `kexec-parse-boot.sh:123`, `kexec-parse-bls.sh:53,59,81`, `kexec-boot.sh:195`, `_build_final_cmdline()` (`initrd/etc/functions.sh:3722-3723`) and `kexec-iso-init.sh:1021,1030` pass menu titles, kernel arguments, `default_kernelopts` or ISO file names from the media into `eval` or unescaped `sed`.

   > The same USB menu on both ROMs (1024x768 QEMU framebuffer).

   > A maintainer is welcome to take them over under their own name.

   I'd also have skipped the serial console block on first reading because the table already gives the results.

7. There is no collapsed “Testing and verification” section in the rendered text. The results, screenshots and limitations are already visible. I'd open Trace 3 to understand the regression comparison before merging.
