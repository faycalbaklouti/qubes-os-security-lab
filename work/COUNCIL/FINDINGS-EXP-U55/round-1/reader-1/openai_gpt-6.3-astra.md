1. **What is this about?**

   Two Xen MSI-X bugs previously identified in source code were reproduced on the hypervisor shipped with Qubes OS 4.3.2. One lets a compromised qube crash the host. The other lets a guest interfere with a device after an administrator forcibly reassigns it.

2. **What goes wrong today, and for whom?**

   - An attacker with root in a suitably configured `sys-net` or `sys-usb` can crash Xen. Everyone using the machine loses their running qubes and unsaved work.
   - An administrator who forcibly detaches a device while an interrupt vector remains bound can leave the old guest with control over the new owner's interrupt masks. In the demonstration, dom0 missed a USB device until the old guest restored interrupt delivery. Normal Qubes OS tools don't perform this sequence.

3. **What does the change do?**

   It adds two advisories, an audit report and supporting test records. It documents the affected configurations, observed effects, limitations and prototype fixes. It doesn't change Xen itself. Neither upstream report has been sent yet.

4. **Why this approach?**

   The earlier audit hadn't demonstrated either effect. Separate tests on source builds and the shipped binary establish what actually happens and which claims remain unproven. Both findings belong with Xen because Qubes excludes denial of service from its security classification and its tools don't expose the forced-detach sequence.

5. **What would you check or ask before merging?**

   - Why did the individual prototype release builds complete only two of three and one of three normal-use boot cycles? Did an unchanged build show comparable timeouts?
   - Can readers independently reproduce the prototype results when the patches aren't published?
   - Does the evidence establish that two vCPUs are necessary, or only that two were sufficient? The single-vCPU case wasn't tested.
   - Is there a basis for promising that Qubes OS will receive the fix through a Xen update when neither report has been sent?
   - Does the linked main proof for advisory 85 distinguish the two prototype variants and their respective results? That page isn't in the supplied text.

6. **Which sentences did I skim or would I have skipped?**

   These repeated information I'd already picked up from the advisories, tables or preceding proof pages:

   - “See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes].” (Both advisories.)
   - “The unsent Xen report describes the bug, reproducer and required fix.”
   - “It omits the patch at Xen's request.”
   - “A bug report for the Xen Project describes the bug, the reproducer and what a fix has to do.”
   - “It has no patch, as the Xen Project asked, and it is written but not sent yet.”
   - “These runs come from the first pass of the audit.” (Both source-build pages.)
   - “The suffixes `dbg` and `rel` mean debug and release.”
   - “The suffix `dbg` marks a debug build and `rel` a release build.”
   - “Its patch isn't published, because the reports to the Xen Project describe the fix in words.” (Both source-build pages.)
   - “The Xen hashes in the logs (`xen_sha256`) are those of the lab builds.” (Both source-build pages.)

7. **Would I open “Testing and verification”?**

   Yes. I'd want to check the negative control and the incomplete normal-use runs before accepting the claims about the prototype fixes. There isn't a collapsed section with that title in the supplied text, though. The results are already visible on the proof pages.
