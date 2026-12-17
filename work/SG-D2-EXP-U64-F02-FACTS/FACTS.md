# Facts for a bug report to the SeaBIOS list (a mail with no patch)

Subject (set by the sender, for reference only): CBFS payloads run without a TPM measurement [sec:low]
To: <email>. Cc: Kevin O'Connor (SeaBIOS maintainer, wrote cbfs_run_payload() and boot_cbfs()) and Stefan Berger (wrote most of the TPM code, src/tcgbios.c).
Write the mail body only: plain text, no Markdown markup and no HTML, lines wrapped near 72 columns except the URL and the table rows.

## What goes wrong

- When SeaBIOS runs as the coreboot payload, it offers CBFS files named img/... as boot entries, and a bootorder file in CBFS can put one of them first.
- Booting such an entry goes through cbfs_run_payload() in src/fw/coreboot.c. It loads the payload's segments and calls its entry point without measuring the payload into the TPM.
- SeaBIOS measures the other code it starts before running it: disk boot sectors, the first 512 bytes of a CD-ROM boot image, and option ROMs.

## Security grounds (all four go in the first paragraph)

- Attacker and what they control: someone who can write the firmware flash but can't change the bootblock, because the board protects it (for example a write-protected flash range that covers it, or Boot Guard). They add an img/ payload and a bootorder file to the rest of the flash.
- Boundary: measured boot. The added payload runs before the OS, and no PCR records it. That matters to anything that relies on PCRs 0 to 7 to notice firmware changes, such as secrets sealed to those PCRs or remote attestation. Say it this way, as who is affected; don't predict what a sealed secret or an attestation service will do, because the test exercised neither.
- Precondition: coreboot with SeaBIOS as its payload, built with TPM measured boot (an option the builder turns on) and without CBFS verification (off by default in coreboot), on a board that protects the bootblock.
- What was shown: in a test in QEMU with swtpm, an added payload ran before the disk boot, and all 24 SHA-256 PCRs matched the boot without it.

## Limits

- Where the attacker can change the bootblock too, this gives them nothing new, because the bootblock measures itself first and can report any value.
- With CBFS verification on, cbfstool also rewrote the bootblock when the test added the two files, so that configuration needs an attacker who can change the bootblock.
- Not tested: real hardware with Boot Guard or with a write-protected range that covers the bootblock.

## What a fix has to do

- cbfs_run_payload() should measure the payload and log an event before it calls the entry point.
- Which PCR and event type to use is the maintainers' choice.

## How it was checked, and how to check a fix

- Build: coreboot main b141b70b for the QEMU q35 board with TPM 2.0 measured boot and SeaBIOS master 28aa4634 as the payload. 28aa4634 is still the head of SeaBIOS master on 17 Dec 2026.
- Boots: QEMU 8.2.2 with KVM and swtpm 0.7.3, with a new TPM state for each boot. A small Linux initramfs printed the SHA-256 PCRs 0 to 23.
- Results, against the stock image:

      Boot                                              Payload ran  PCRs that differ (0-23)
      stock image + img/ payload + bootorder            yes          none
      stock image, one byte changed in romstage         no           2 and 10

  The second row is a control: it shows that a change to a measured file moves PCRs.
- The files coreboot measures (bootblock, romstage, postcar, ramstage, SeaBIOS itself as fallback/payload, and the FMAP) have the same SHA-256 in both images. Only bootorder and the img/ payload are new.
- SeaBIOS passes the same 17 events to the OS in both boots.
- To check a fix: boot the image with and without the added payload, each with a fresh TPM, and compare the PCRs. Today they match. With a fix, at least one PCR differs, and the event log has an entry for the payload.
- Proof page with the setup, every boot, the file hashes and the scripts:
  https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7e36b1be0d28bd3f44f7c76c99f39a6a165f0ff4/proofs/seabios__seabios__cbfs-payload-unmeasured

## Why there is no patch

- The report comes from an audit that AI models run. The sender contributes under a pseudonym, and SeaBIOS commits need a real-name Signed-off-by, so the mail carries no patch and leaves the change to a maintainer.

## The last line of the mail, exactly

Written with AI assistance: Gemini 4 Neon found the problem, Claude Opus 5.5 reproduced it in QEMU, Claude Fable 5.1 wrote this report, GPT 6.3 Astra reviewed the text, and no person re-ran the steps by hand.

## Leave out

Qubes OS, Anti Evil Maid, the coreboot bug about measuring the bootblock under CBFS verification, the open SeaBIOS change 96058 about the event log, the audit's first test run, any prototype fix, which PCR to use, test run names, and serial log lines.
