# Council FINDINGS-EXP-U64, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 55 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U64/round-3/cut-docs-prose.patch` (30 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The precondition is coreboot with TPM measured boot and without CBFS verification, on a board that keeps the bootblock from changing, for example with a write-protected range that covers it." WITH "This requires coreboot with TPM measured boot, no CBFS verification and a protected bootblock."
- REPLACE "In a test in QEMU with swtpm, an added payload ran before the disk boot, and all 24 SHA-256 PCRs matched the boot without it." WITH "In QEMU with swtpm, the added payload ran before disk boot without changing any of the 24 SHA-256 PCRs."
- REPLACE "Rating: low. Measured boot is an option in coreboot, the bootblock must be protected while the rest of the flash is not, and CBFS verification must be off." WITH "Rating: low. Measured boot is optional in coreboot, and the issue requires the combination above."
- DELETE "Qubes OS Anti Evil Maid doesn't use these PCRs in its default setup."
- REPLACE "In the test it measured the bootblock, romstage, postcar, ramstage, SeaBIOS and the flash map, and all of them were the same in the image with the added files." WITH "In the test it measured the bootblock, romstage, postcar, ramstage, SeaBIOS and the flash map. None changed when the files were added."
- REPLACE "A user who changed the seal list to firmware PCRs on such a machine relies on what SeaBIOS measures." WITH "Sealing to firmware PCRs on such a machine relies on what SeaBIOS measures."
- REPLACE "In dom0, this prints the seal list of Anti Evil Maid:" WITH "To print the Anti Evil Maid seal list in dom0:"
- REPLACE "The audit also found a coreboot bug that leaves the bootblock and romstage out of PCR 2 when CBFS verification is on, and two small bugs in Dasharo edk2." WITH "It also found a coreboot bug that omits the bootblock and romstage from PCR 2 under CBFS verification, and two small Dasharo edk2 bugs."
- REPLACE "The second run repeated the coreboot and SeaBIOS tests with independent builds of current upstream code and independent scripts." WITH "The second run repeated the coreboot and SeaBIOS tests with independent upstream builds and scripts."
- REPLACE "The first run reported the size of the flash write for the password and a check of the event log for the setting digests, but its logs show neither." WITH "The first run's logs show neither the reported password write size nor the reported event log check for setting digests."
- REPLACE "The first run also wrote "secret shown" for the Anti Evil Maid boots that unsealed. Their records show that the freshness token unsealed and was valid, and they don't show the screen." WITH "The first run reported "secret shown", but the Anti Evil Maid records confirm only that the freshness token unsealed and was valid. They don't show the screen."
- REPLACE "The first run booted Dasharo v0.2.1-rc1 and v0.3.0-rc2 for QEMU q35 with swtpm. It reproduced two known Dasharo issues, neither seen on v0.3.0-rc2." WITH "The first run reproduced two known Dasharo issues on v0.2.1-rc1 but saw neither on v0.3.0-rc2. Both ran on QEMU q35 with swtpm."
- REPLACE "The first run's harness replayed the event logs, but these logs hold the PCR values of each bank and not the replay output." WITH "The first run's harness replayed the event logs. The logs contain each bank's PCR values but no replay output."
- REPLACE "The warning counted down from 30 seconds. Lines 1609 to 1623 of [d21-D10](logs/d21-D10-runtime-fum.serial.log) show one frame of it, with the screen borders, control codes and blank lines removed:" WITH "The warning counted down from 30 seconds. One frame from [d21-D10](logs/d21-D10-runtime-fum.serial.log), lines 1609 to 1623, without borders, control codes or blank lines:"
- REPLACE "On v0.2.1-rc1, both rejected capsules left the status `0x8000000000000006` in their result variables. The variables are `Capsule0000` and `Capsule0001`." WITH "On v0.2.1-rc1, both rejected capsules returned `0x8000000000000006`. Their result variables were `Capsule0000` and `Capsule0001`."
- REPLACE "Dasharo firmware measures its Setup settings into PCR 1. The audit made three claims about the edk2 library that does this, `DasharoVariablesLib.c`. The verification refuted one as a security issue and confirmed the other two as small bugs without security impact." WITH "Dasharo's edk2 library `DasharoVariablesLib.c` measures Setup settings into PCR 1. Verification ruled out one security claim and confirmed two small bugs without security impact."
- DELETE "The password variables are not among them."
- REPLACE "Only the source confirms this. The event log check that the first run reported has no recorded output." WITH "Only the source confirms this. The first run recorded no output from its reported event log check."
- REPLACE "With `CHAR16 *SortBuf;` the harness sorts the 7 names and exits with 0." WITH "With `CHAR16 *SortBuf;` the harness sorts all 7 names and exits 0."
- REPLACE "In a virtual machine without TXT, that default setup refused to seal, as it should." WITH "Without TXT, the virtual machine refused to seal by default."
- REPLACE "Each boot below then started Qubes OS from the sealed system, and its record holds the PCRs and the journal of `anti-evil-maid-unseal`." WITH "Each boot used the sealed Qubes OS system. Its record contains the PCRs and the `anti-evil-maid-unseal` journal."
- REPLACE "Serial logs of nine of the boots are in [logs/serial/](logs/serial/AEM-A5-img-probe-chain.serial.log), and those of A5, B5 and D2 show the payload line, those of B2 and C2 the changed bootblock banner." WITH "Nine boots have [serial logs](logs/serial/AEM-A5-img-probe-chain.serial.log). A5, B5 and D2 show the payload line. B2 and C2 show the changed bootblock banner."
- REPLACE "On x86 boards that keep the bootblock in CBFS, coreboot with CBFS verification and TPM measured boot fails to measure the bootblock, and then drops the romstage measurement too. The boot goes on, and neither stage reaches PCR 2 or the event log." WITH "On x86 boards with the bootblock in CBFS, coreboot with CBFS verification and TPM measured boot fails to measure the bootblock, then skips romstage measurement. Boot continues without either stage in PCR 2 or the event log."
- REPLACE "The rows come from [compare.txt](logs/compare.txt), and [variants.log](logs/variants.log) has the hashes of each image and of its measured files." WITH "[compare.txt](logs/compare.txt) gives the results. [variants.log](logs/variants.log) lists the hashes of each image and its measured files."
- REPLACE "The first run found the same with its own coreboot `f7f284cf` builds." WITH "The first run reproduced this with coreboot `f7f284cf`."
- REPLACE "The images differ only as listed below. [variants.sh](scripts/variants.sh) made the variants from the built images and recorded the hashes in [variants.log](logs/variants.log)." WITH "[variants.sh](scripts/variants.sh) made only the changes below and recorded the hashes in [variants.log](logs/variants.log)."
- REPLACE "The rows come from [compare.txt](logs/compare.txt)." WITH "Source: [compare.txt](logs/compare.txt)."
- REPLACE "The payload prints one line and returns to SeaBIOS before disk boot. Lines 1110 to 1117 of [A-probe/serial.log](logs/runs/A-probe/serial.log):" WITH "The payload returns to SeaBIOS before disk boot ([A-probe/serial.log](logs/runs/A-probe/serial.log), lines 1110 to 1117):"
- REPLACE "The first run of the audit used other builds:" WITH "The first run used:"
- REPLACE "The verification didn't repeat the Anti Evil Maid boots of the first run, which sealed to the firmware PCRs." WITH "Verification didn't repeat the first run's Anti Evil Maid boots sealed to firmware PCRs."

### Reader

1. This is a measured boot audit of coreboot, SeaBIOS and Dasharo on an emulated board. It documents one low-priority SeaBIOS security issue, several bugs and the evidence for dismissing other suspected security issues. It also explains what the findings mean for Qubes OS users.

2. Users who rely on firmware PCRs for sealing secrets or remote attestation can miss a change to executable firmware. The SeaBIOS issue requires measured boot, no CBFS verification and a protected bootblock with the rest of the flash writable. The audit identified no physical board with that combination. The default Qubes OS Anti Evil Maid configuration doesn't rely on those PCRs.

3. It adds an advisory, an audit report and five proof pages. It documents the affected configurations, experimental results, limitations and what a fix should accomplish. It doesn't submit a firmware fix.

4. The audit distinguishes missing measurements that defeat a security guarantee from missing measurements that leave an incomplete record. The distinction rests on what the attacker can change under each configuration. The narrow prerequisites and lack of an identified affected deployment explain the low rating.

5. I'd check three things before merging:
   - Does any supported physical board have the flash protection and firmware configuration the advisory requires? If none is known, is the distinction between demonstrated behavior and practical exposure clear throughout?
   - The audit table says adding the payload with CBFS verification rewrote the bootblock. The Anti Evil Maid proof says it *probably* did. Do the first run's records establish that, or is it an inference from the second run?
   - Can a reader independently verify the Dasharo event log replay results? The proof says the logs contain PCR values but no replay output.

6. I would have skimmed these sentences, particularly where they recur across the proof pages:

   > KSM merges identical pages and can affect timing and memory use, but not PCR values.

   > It merges identical memory pages, which can change timing and memory figures but not PCR values.

   > The audit notes list the other findings.

   > The audit notes list all findings.

   > Where the two runs differ, the second run stands.

   > Each boot used the sealed Qubes OS system.

   > The logs are copied unchanged.

   > Nothing else was changed.

   > Written with AI assistance.

7. There is no collapsed section titled “Testing and verification” in the supplied text. I'd open the PCR comparison and the two Anti Evil Maid journals. Those are the shortest way to check the central claim and distinguish successful token unsealing from proof that the secret appeared on screen.
