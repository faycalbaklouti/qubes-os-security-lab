# Council FINDINGS-EXP-U64, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 45 cuts applied, 1 not found | - | - | 66 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U64/round-2/cut-docs-prose.patch` (45 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "SeaBIOS doesn't measure that payload into the TPM, so the code gets past measured boot." WITH "The payload bypasses measured boot because SeaBIOS doesn't measure it into the TPM."
- REPLACE "No board with that combination is known to this audit, which didn't survey hardware." WITH "The audit found no such board but didn't survey hardware."
- REPLACE "The first run tested that setup in a Qubes OS 4.3.2 virtual machine. After an added payload ran, Anti Evil Maid still unsealed its freshness token" WITH "In the first run on a Qubes OS 4.3.2 virtual machine with that setup, Anti Evil Maid still unsealed its freshness token after the added payload ran"
- REPLACE "The build options are in the coreboot `.config`, which coreboot also stores in the image as the CBFS file `config`." WITH "coreboot stores its `.config` in the image as the CBFS file `config`."
- REPLACE "To see which payloads a firmware image can boot this way, list its CBFS with `cbfstool <image> print` and look for names that start with `img/`." WITH "To list bootable CBFS payloads, run `cbfstool <image> print` and look for names starting with `img/`."
- REPLACE "The test image with the added payload listed these files, among others:" WITH "The modified test image included:"
- REPLACE "Reading the image back from the flash of a running machine was not tested in this audit." WITH "The audit didn't test reading flash on a running machine."
- REPLACE "The other findings of the audit are on its [notes page](../../docs/audits/exp-u64-2026-12-15.md)." WITH "See the [audit notes](../../docs/audits/exp-u64-2026-12-15.md) for other findings."
- REPLACE "The audit found one low-priority security issue. SeaBIOS, when it runs as the coreboot payload, starts payloads from the firmware flash without measuring them into the TPM, so a payload added there leaves the PCRs unchanged." WITH "The audit found one low-priority security issue: as the coreboot payload, SeaBIOS runs added flash payloads without measuring them into the TPM, leaving the PCRs unchanged."
- REPLACE "The second run repeated the coreboot and SeaBIOS tests with its own builds of current upstream code and its own scripts." WITH "The second run repeated the coreboot and SeaBIOS tests with independent builds of current upstream code and independent scripts."
- REPLACE "The second run changed the coreboot rating from `sec:mid` to `bug:mid` for the design reason above." WITH "coreboot: `sec:mid` to `bug:mid` for the design reason above."
- REPLACE "The second run lowered the SeaBIOS rating from mid to low." WITH "SeaBIOS: mid to low."
- REPLACE "The second run refuted the `sec:low` rating for the missing password measurement." WITH "Missing password measurement: `sec:low` refuted."
- REPLACE "The second run lowered both the value-only hash and sort buffer ratings from `bug:mid` to `bug:low`." WITH "Value-only hash and sort buffer: both `bug:mid` to `bug:low`."
- REPLACE "The first run also counted a fourth bad input to the Dasharo Tools Suite, whose log shows three." WITH "It also counted four bad inputs to the Dasharo Tools Suite, but the log shows three."
- REPLACE "Two of its checks reproduced issues that Dasharo already tracks, and neither issue showed up on v0.3.0-rc2." WITH "It reproduced two known Dasharo issues, neither seen on v0.3.0-rc2."
- REPLACE "The first run's harness replayed the event logs. The logs contain each bank's PCR values but no replay output." WITH "The first run's harness replayed the event logs, but the logs contain only the PCR values for each bank, not the replay output."
- REPLACE "The SHA-384 PCR 2 of d21-D1b in the log, `E1D2CD0170C41DA8...`, is the value that the first run reported as not matching." WITH "The first run reported a mismatch for d21-D1b's logged SHA-384 PCR 2, `E1D2CD0170C41DA8...`."
- REPLACE "After the OS asked for firmware update mode, the next boot showed a warning and waited for a key press. Without a key press, the OS booted normally (log line 2592)." WITH "After the OS requested firmware update mode, the next boot showed a warning, waited for a key press and booted normally without one (log line 2592)."
- REPLACE "On v0.2.1-rc1, both rejected capsules left the status `0x8000000000000006` in their result variables. The variables are `Capsule0000` and `Capsule0001`." WITH "On v0.2.1-rc1, both rejected capsules left status `0x8000000000000006` in `Capsule0000` and `Capsule0001`."
- REPLACE "Dasharo firmware measures its Setup settings into PCR 1. The audit made three claims about the edk2 library that does this, `DasharoVariablesLib.c`." WITH "Dasharo's `DasharoVariablesLib.c` measures Setup settings into PCR 1."
- REPLACE "Its copy of the file is the same as in the build that the first run tested, edk2 `994cdd45`." WITH "The file matches the first run's build, edk2 `994cdd45`."
- REPLACE "Only the source confirms this. The logs lack output from the first run's reported event log check." WITH "Only the source confirms this; the first run's reported event log check has no recorded output."
- REPLACE "The exit code 141 of the first case comes from the pipe into `head`, not from the sanitizer." WITH "The first case exited 141 because of the pipe to `head`, not the sanitizer."
- REPLACE "The first run of the audit then sealed to PCRs 0 to 7 and 13 instead, a setup that Qubes OS doesn't ship, and booted 14 firmware variants." WITH "The first run then booted 14 firmware variants with a seal list Qubes OS doesn't ship: PCRs 0 to 7 and 13."
- DELETE "Qubes OS doesn't rely on these results in its default setup, which needs TXT and refuses to seal without it."
- REPLACE "The results matter to a user who changed the seal list to firmware PCRs on a coreboot machine with SeaBIOS. For that user, a payload added to the flash goes unnoticed, which the [SeaBIOS advisory](../../advisories/04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md) covers." WITH "Users who seal to firmware PCRs on coreboot with SeaBIOS won't detect an added flash payload (see the [SeaBIOS advisory](../../advisories/04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md))."
- REPLACE "The harness's direct unseal check failed on every boot with `tpmzsrk: command not found`. This harness error says nothing about Anti Evil Maid." WITH "The direct unseal check failed on every boot with `tpmzsrk: command not found`, a harness error unrelated to Anti Evil Maid."
- REPLACE "The lookup fails, as does the subsequent romstage measurement. The later stages are measured as usual." WITH "The lookup and the subsequent romstage measurement fail. Later stages are still measured."
- REPLACE "The first run of the audit found the same on coreboot `f7f284cf` with its own builds, in QEMU 9.1.3 without KVM and swtpm 0.9.0, as it recorded them, with KSM on." WITH "The first run found the same with its own coreboot `f7f284cf` builds. It recorded QEMU 9.1.3 without KVM, swtpm 0.9.0 and KSM on."
- REPLACE "By the notes of that run, the build also had CBFS verification on." WITH "The run notes also report CBFS verification was on."
- REPLACE "The two logs end when coreboot starts its payload, so they hold the measurement log of coreboot and no PCR list." WITH "Both logs end at payload launch and contain coreboot measurements but no PCR list."
- REPLACE "On 16 December 2026, coreboot `main` at `3123d7cd` still had the same lookup on that branch, at line 87 of the file." WITH "On 16 December 2026, coreboot `main` at `3123d7cd` still used that lookup at `crtm.c` line 87."
- REPLACE "The test change above shows one way to fix it, and the Dasharo skip shows another." WITH "The test change and Dasharo's skip show two possible fixes."
- REPLACE "As the coreboot payload, SeaBIOS can run a second payload from the firmware flash without measuring it into the TPM. Such payloads are CBFS files named `img/...`." WITH "As the coreboot payload, SeaBIOS can run `img/...` files from CBFS without measuring them into the TPM."
- REPLACE "The test ran on an emulated board in QEMU with swtpm, without any hardware flash protection." WITH "The test used QEMU and swtpm without hardware flash protection."
- REPLACE "The images differ only as listed below. [variants.sh](scripts/variants.sh) made the variants from the built images and recorded the hashes in [variants.log](logs/variants.log)." WITH "[variants.sh](scripts/variants.sh) made only the changes below and recorded the hashes in [variants.log](logs/variants.log)."
- REPLACE "The test payload prints one line and returns to SeaBIOS, which then boots the disk." WITH "The payload prints one line and returns to SeaBIOS before disk boot."
- REPLACE "SeaBIOS measures the other code it starts before running it. It measures disk boot sectors at" WITH "Before running other code, SeaBIOS measures disk boot sectors at"
- REPLACE "These two runs therefore don't fit the attacker of the advisory, who must leave the bootblock unchanged." WITH "Both runs fall outside the advisory's threat model, which requires an unchanged bootblock."
- REPLACE "Each of the two runs with the payload prints the line" WITH "Both payload runs print"
- REPLACE "The prototype and the test payload of the first run are not published." WITH "The first run's prototype and test payload are unpublished."
- REPLACE "KSM merges identical memory pages, which can change timing and memory figures but not PCR values." WITH "KSM merges identical pages and can affect timing and memory use, but not PCR values."
- REPLACE "Host names and internal paths in the logs were replaced with neutral words such as `kvm-host` and `/lab`. The logs are otherwise unchanged." WITH "Only host names and internal paths were replaced in the logs, for example with `kvm-host` and `/lab`."
- REPLACE "Host names and internal paths in the logs were replaced with neutral words such as `build-host` and `/work`. The logs are otherwise unchanged." WITH "Only host names and internal paths were replaced in the logs, for example with `build-host` and `/work`."

### Reader

1. The audit found that SeaBIOS can run an added firmware payload without changing any TPM measurements. It documents one low-priority security issue, a separate coreboot measurement bug and two Dasharo bugs. The default Qubes OS Anti Evil Maid configuration is unaffected.

2. Users who rely on firmware PCRs to detect tampering can miss an added payload. This requires coreboot with SeaBIOS, measured boot enabled, CBFS verification disabled and an attacker who can write the flash outside a protected bootblock. The audit demonstrated this in an emulator but identified no affected physical board.

3. It adds an advisory, an audit report and five proof pages. It documents how to identify an affected configuration, explains the limits of the evidence and describes how to check a future fix. It doesn't change the firmware.

4. Measuring the payload before execution would make it visible to attestation and sealing policies. PCR 4 follows the existing SeaBIOS convention for boot sectors. The low rating reflects the narrow configuration required and the lack of a confirmed hardware example.

5. I'd check three things before merging:
   - The advisory's affected-user checklist doesn't explicitly require an immutable bootblock, although the security argument does. Should it?
   - The audit table says adding the payload with CBFS verification rewrites the bootblock. The Anti Evil Maid proof says it *probably* did so in that run. Is there a recorded comparison for that particular image?
   - The Dasharo proof says every setting change moved PCR 1, but its table lists neither the password nor Secure Boot as changing PCR 1. Which settings does that sentence cover?

6. I skimmed these repeated or secondary sentences:

   - “The audit covered SeaBIOS at commit `28aa4634` with coreboot at `b141b70b`.”
   - “Its first run used SeaBIOS 1.17.0 with coreboot `f7f284cf`.”
   - “Where the two runs differ, the second run stands.”
   - “KSM merges identical pages and can affect timing and memory use, but not PCR values.”
   - “KSM merges identical memory pages, which can change timing and memory figures but not PCR values.”
   - “It merges identical memory pages, which can change timing and memory figures but not PCR values.”
   - “The audit notes list all findings.”
   - “The audit notes list the other findings.”
   - “The logs are otherwise unchanged.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open the PCR comparison and the A5 and D2 journals. Those are the shortest checks of the central claim and whether the prototype changed the outcome.
