1. **What is this about?**

   This documents an audit of Heads, the fwupd Heads updater and Anti Evil Maid on Qubes OS 4.3.2. It adds two low-priority security advisories, confirms a previously reported high-priority Heads issue and records six other findings.

2. **What goes wrong today, and for whom?**

   - Users running upstream fwupd's experimental Heads updater can have an attacker-controlled ROM staged in dom0 by a compromised UpdateVM. The package shipped with Qubes OS 4.3.2 rejects the forged metadata. No firmware flashing was demonstrated.
   - Heads users whose boot partition was modified offline can see a misleading package-update notice instead of the usual compromise warning. The integrity check still works, but the owner might approve the tampered files.
   - The audit also covers an existing ISO verification vulnerability, failed downloads, misleading Heads dialogs and problems with the Anti Evil Maid documentation and diagnostics.

3. **What does the change do?**

   It adds two advisories and an audit report with affected versions, workarounds, verification instructions, links to evidence and explicit testing limits. It doesn't change the affected software.

4. **Why this approach?**

   The two Heads security issues already have upstream reports, and fwupd's reporting forms exclude AI-filed reports. The tracker gives users the findings and evidence without duplicating those reports. The rationale for splitting these particular findings into separate advisories is implicit.

5. **What would you check or ask before merging?**

   - Does the evidence support the entire fwupd release range? The live test used a modified development build, while the release assessment comes from source inspection.
   - Can the opening paragraph of the audit make the rollback result unambiguous? “An older signed `/boot` played back” sounds like a successful rollback, although the later section says the TPM stopped it.
   - Is “Six findings have no security impact” stronger than the evidence supports? I'd distinguish an absence of demonstrated impact from proof that none exists.
   - Does the unconditional claim about the ROM destination follow from the conditional test result described immediately afterward?
   - Do the linked logs, screenshots and proof pages resolve and support the stated conclusions, particularly the distinction between staging a ROM and flashing one?

6. **Which sentences did I skim or would I have skipped?**

   These mostly repeat information already established elsewhere:

   > The release range comes from the tagged source.

   > The test stopped once the file was written.

   > The [proof folder][proof] has the setup, all runs, the scripts and the stand-in certificates.

   > See the [audit notes][audit] for other findings.

   > No duplicate report was filed.

   > The [proof folder][proof] has the setup, the other tamper cases and the logs.

   > See the [audit notes][audit] for the other findings of this audit.

   > Nothing new went upstream.

   > Verification reclassified the kernel update finding from informational to a design limit.

   > The owner must dismiss it again.

   > This is confusing but safe.

   > Written with AI assistance.

   I also skimmed the model attribution lines and the repeated explanation of why the proposed fix for the stale Heads dialog was unsafe.

7. **Would I open “Testing and verification”?**

   Yes, particularly to check the modified fwupd build, the scratch destination and the actual warning dialogs. There is no collapsed “Testing and verification” section in the supplied text. The evidence is already visible under “Evidence,” “How,” “Checked and found clean” and “Not tested.”
