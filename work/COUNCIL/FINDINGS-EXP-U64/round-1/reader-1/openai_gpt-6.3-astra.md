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
