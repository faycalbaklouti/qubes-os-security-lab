# Council FINDINGS-EXP-U64, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 53 cuts applied, 0 not found | - | - | 60 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U64/round-1/cut-docs-prose.patch` (53 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "SeaBIOS doesn't measure that payload into the TPM, so the code gets past measured boot, which records what runs before the OS." WITH "SeaBIOS doesn't measure that payload into the TPM, so the code gets past measured boot."
- REPLACE "This matters to anyone who relies on PCRs 0 to 7 of such a machine to notice a change to its firmware. That includes a secret sealed to those PCRs and a remote attestation service." WITH "This affects secrets sealed to PCRs 0 to 7 and remote attestation services that rely on those PCRs to detect firmware changes."
- REPLACE "The first run of the audit tried that setup on Qubes OS 4.3.2 in a virtual machine." WITH "The first run tested that setup in a Qubes OS 4.3.2 virtual machine."
- REPLACE "The test image matched the first condition with these lines:" WITH "The test image used these settings:"
- REPLACE "The default line, which leaves out the firmware PCRs, is:" WITH "The default is:"
- REPLACE "In the test image with the added payload, the listing had these two lines among the others:" WITH "The test image with the added payload showed:"
- REPLACE "In the first run, a prototype change to SeaBIOS that measures the payload into PCR 4 made PCR 4 differ." WITH "In the first run, PCR 4 differed when a SeaBIOS prototype measured the payload into it."
- REPLACE "The added payload printed its marker and returned, and SeaBIOS then booted the disk. Lines 1110 to 1117 of the serial log of that boot:" WITH "The payload printed its marker and returned before SeaBIOS booted the disk (serial log, lines 1110 to 1117):"
- DELETE "The audit ran twice, with different models."
- REPLACE "The first run rated the coreboot bug `sec:mid`. The second rated it `bug:mid`, for the design reason above." WITH "The second run changed the coreboot rating from `sec:mid` to `bug:mid` for the design reason above."
- REPLACE "The first run rated the SeaBIOS issue mid. The second rated it low." WITH "The second run lowered the SeaBIOS rating from mid to low."
- REPLACE "The first run rated the missing password measurement `sec:low`. The second refuted it as a security issue." WITH "The second run refuted the `sec:low` rating for the missing password measurement."
- REPLACE "The first run rated the value-only hash and the sort buffer `bug:mid`. The second rated both `bug:low`." WITH "The second run lowered both the value-only hash and sort buffer ratings from `bug:mid` to `bug:low`."
- REPLACE "Some claims of the first run have no output in its logs, so these pages leave them out. They are the size of the flash write when the password was set, and a check of the event log for the setting digests." WITH "The first run's logs show neither the flash write size when the password was set nor the event log check for setting digests."
- REPLACE "The SeaBIOS issue needs SeaBIOS as the coreboot payload. Firmware with an edk2 payload, such as the Dasharo builds tested here, boots without SeaBIOS." WITH "The issue requires SeaBIOS as the coreboot payload, so it doesn't affect the Dasharo builds tested here, which use edk2."
- REPLACE "The first run of the audit booted Dasharo for QEMU q35, versions v0.2.1-rc1 and v0.3.0-rc2, with swtpm, and checked measured boot, Secure Boot and firmware updates." WITH "The first run booted Dasharo v0.2.1-rc1 and v0.3.0-rc2 for QEMU q35 with swtpm."
- DELETE "Most checks found the firmware working as intended."
- REPLACE "The first run replayed the event logs in its harness, and these logs hold the PCR values of each bank but not the replay output." WITH "The first run's harness replayed the event logs. The logs contain each bank's PCR values but no replay output."
- REPLACE "With no key pressed, the firmware went on to a normal boot of the OS (line 2592 of the log)." WITH "Without a key press, the OS booted normally (log line 2592)."
- REPLACE "Both rejected capsules on v0.2.1-rc1 left the error status `0x8000000000000006` in their two result variables. The variables are `Capsule0000` and `Capsule0001`." WITH "On v0.2.1-rc1, both rejected capsules left status `0x8000000000000006` in `Capsule0000` and `Capsule0001`."
- REPLACE "The capsule with a driver ran its test driver, which printed a marker during the update boot." WITH "The capsule's test driver printed a marker during the update boot."
- REPLACE "With Secure Boot on before and after the update, the driver itself read `SecureBoot` as 0 while it ran." WITH "The driver read `SecureBoot` as 0 while it ran."
- DELETE "These checks used the QEMU q35 builds only."
- DELETE "- A second run by the verification."
- REPLACE "Dasharo firmware measures its Setup settings into PCR 1 with a library in its edk2 tree. The library is `DasharoVariablesLib.c`, and the audit made three claims about it." WITH "Dasharo's edk2 library `DasharoVariablesLib.c` measures Setup settings into PCR 1."
- REPLACE "list the other findings of the same audit." WITH "list the other findings."
- REPLACE "Every setting that it guards is measured when it changes, as the rows above show." WITH "Every setting it guards is measured when it changes."
- REPLACE "Clearing the password takes a write to the flash, and the password never protected the flash." WITH "Clearing the password requires writing to flash, which the password never protected."
- REPLACE "The event that it logs carries the full UEFI variable record, with the name and the vendor GUID." WITH "The logged event contains the full UEFI variable record, including the name and vendor GUID."
- REPLACE "This is confirmed in the source only. The first run reported a check of the event log, but its output isn't in these logs." WITH "Only the source confirms this. The logs lack output from the first run's reported event log check."
- REPLACE "as the swap buffer for elements of 8 bytes, the size of a pointer to a name." WITH "as the swap buffer for 8-byte name pointers."
- DELETE "The fix is the declaration `CHAR16 *SortBuf;`."
- REPLACE "the script of the first run for the Secure Boot boot." WITH "the first run's Secure Boot script."
- DELETE "Those two cases are the SeaBIOS and coreboot findings of this audit."
- REPLACE "These runs come from the first run of the audit, and the verification didn't repeat them." WITH "The verification didn't repeat these boots."
- REPLACE "The table covers PCRs 0 to 7 and 13, the ones in the seal list." WITH "The table covers only the sealed PCRs, 0 to 7 and 13."
- REPLACE "Journal of boot A5, from its record" WITH "Journal of boot A5"
- REPLACE "Journal of boot D2, from its record" WITH "Journal of boot D2"
- REPLACE "Each record also ends with a direct unseal check of the harness, which failed in every boot with `tpmzsrk: command not found`. That check is a harness error and shows nothing about Anti Evil Maid." WITH "The harness's direct unseal check failed on every boot with `tpmzsrk: command not found`. This harness error says nothing about Anti Evil Maid."
- REPLACE "Whether the text secret appeared on the screen. The records hold the journal and not the screen." WITH "Whether the text secret appeared on screen. Only the journal was recorded."
- REPLACE "This is a bug without security impact, for the reason given [below](#why-this-is-not-a-security-issue)." WITH "This bug has [no security impact](#why-this-is-not-a-security-issue)."
- REPLACE "The finding stays in this tracker and was not sent upstream." WITH "This finding stays in the tracker, unreported upstream."
- REPLACE "So the lookup fails, and the romstage measurement right after it fails too." WITH "The lookup fails, as does the subsequent romstage measurement."
- REPLACE "It was written to test the finding. It is not a reviewed patch." WITH "This test change hasn't been reviewed."
- DELETE "Two boots of that run show that verified boot itself works."
- REPLACE "Where the bootblock can be changed, it is the code that measures itself first, so it can report any value whether this bug is there or not." WITH "A writable bootblock measures itself first, so it can report any value even without this bug."
- REPLACE "So the missing events make the event log and remote attestation incomplete, but they give an attacker no way past measured boot." WITH "The missing events leave the log and remote attestation incomplete but don't let an attacker bypass measured boot."
- REPLACE "SeaBIOS, when it runs as the coreboot payload, can boot a second payload stored in the firmware flash. Such payloads are CBFS files named `img/...`, and SeaBIOS runs them without measuring them into the TPM." WITH "As the coreboot payload, SeaBIOS can run a second payload from a CBFS file named `img/...` in firmware flash without measuring it into the TPM."
- DELETE "The files that coreboot measures are the same in A and A-probe."
- REPLACE "That function loads the segments and calls the entry point, with no call into the TPM code on the way." WITH "It loads the segments and calls the entry point without calling the TPM code."
- REPLACE "The excerpts used for this audit are in [src-seabios.txt](logs/source/src-seabios.txt)." WITH "See [source excerpts](logs/source/src-seabios.txt)."
- DELETE "It found the same with its own test payload, with and without verified boot."
- DELETE "Three more boots of the first run show measurements that work."

### Reader

1. The audit found that SeaBIOS can run code added to the firmware flash without changing the TPM measurements. It also documents separate coreboot and Dasharo bugs and explains why the researchers classified only the SeaBIOS finding as a security issue.

2. Someone who can modify the firmware flash outside a protected bootblock can run code before the operating system without changing the measurements used to detect tampering. This affects users who rely on firmware PCRs on coreboot systems with SeaBIOS, measured boot enabled and CBFS verification disabled. The default Qubes OS Anti Evil Maid configuration is unaffected.

3. It adds an advisory, audit notes and five proof pages. It documents a proposed fix that measures the payload before execution, but includes no SeaBIOS patch.

4. SeaBIOS is responsible for measuring the payload because it loads and executes it. PCR 4 would follow its existing treatment of boot sectors. The low rating reflects the narrow hardware and configuration requirements.

5. Before merging, I'd ask:

   - Can the Anti Evil Maid results table explain why the payload ran with verified boot enabled even though the advisory requires CBFS verification to be disabled? The explanation about the rewritten bootblock appears much later, in a separate proof page.
   - Is there a known physical board with the flash protection arrangement the advisory describes? The distinction between a demonstrated emulated result and an affected installation matters here.
   - What supports the claim that every setting protected by the Dasharo password is measured? The table shows a selection of settings.
   - Why does the capsule results table say Secure Boot was on when the driver itself read `SecureBoot` as 0? I'd distinguish the setting before the update from the state during execution.
   - Can the claim that an unfamiliar payload indicates tampering distinguish legitimate vendor-installed payloads from unauthorized additions?

6. I would have skimmed these sentences:

   > Where the two runs differ, the second run stands.

   > The second run changed the coreboot rating from `sec:mid` to `bug:mid` for the design reason above.

   > The second run lowered the SeaBIOS rating from mid to low.

   > The second run refuted the `sec:low` rating for the missing password measurement.

   > The second run lowered both the value-only hash and sort buffer ratings from `bug:mid` to `bug:low`.

   > The first run also counted a fourth bad input to the Dasharo Tools Suite, whose log shows three.

   > KSM merges identical memory pages, which can change timing and memory figures but not PCR values.

   > Host names and internal paths in the logs were replaced with neutral words such as `build-host` and `/work`.

   > Host names and internal paths in the logs were replaced with neutral words such as `kvm-host` and `/lab`.

   > The logs are otherwise unchanged.

   I also skimmed the repeated model attribution and AI disclosure lines after the first page.

7. There is no section titled “Testing and verification” in the rendered text. I would open the PCR comparison and both Anti Evil Maid journal folds. They address the key question: did the added code execute while the measurements stayed unchanged and the freshness token still unsealed?
