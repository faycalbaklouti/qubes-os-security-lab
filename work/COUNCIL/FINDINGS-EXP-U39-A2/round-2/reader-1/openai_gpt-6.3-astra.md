1. This documents eleven bugs in how Xen manages interrupts and memory mappings for PCI devices assigned to virtual machines. Three can be triggered by an HVM guest without compromising its device model. The advisory focuses on one that leaves a device unusable by its next owner.

2. A compromised qube with a PCI device that supports both MSI and MSI-X can leave the next qube without interrupts from that device. In the test, the next qube couldn't see its USB tablet. Other findings include host crashes, lost interrupts and a host memory page being cleared during normal device reassignment.

3. The change adds an advisory, an audit report and supporting test records. It distinguishes failures reproduced on the shipped hypervisor from those seen only on source builds or inferred from code. It documents prototype fixes but doesn't change Xen or ship a fix.

4. The distinction between guest access and a compromised device model explains why only three findings qualify as security issues under Xen's rules. Qubes OS excludes denial of service from its threat model. For the main advisory, refusing MSI while MSI-X entries remain mapped prevents Xen from losing track of those entries.

5. I'd ask about three claims before merging:
   - What supports “The effect on the next qube doesn't depend on the device” when only one emulated controller without a reset method was tested?
   - Does “All eleven defects are in both the Qubes OS 4.3.2 hypervisor and upstream Xen” mean the code is present, or that all eleven failures occur on the shipped binary? The results establish different things for different bugs.
   - For the VT-d overwrite, can the text distinguish the observed change to the remapping entry from the predicted loss of interrupts? The runs didn't measure interrupt delivery.

6. I skimmed these sentences, particularly where they repeated across proof pages:

   > The first pass reviewed all 17,979 lines in 15 files.

   > Verification made all eleven `bug:low`.

   > Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit.

   > Nested under QEMU Q35 with KVM and emulated Intel VT-d.

   > KSM was on in the outer host, which can change timing but not these results.

   > A small dom0 with the `xl` toolstack and an HVM test guest.

   > A Xen Test Framework PV domain played the device model.

   > Only internal names changed.

   > Lab paths and names became `<lab>` and `lab`.

   > The identifiers and keys of the test program use `probe`.

   > Written with AI assistance.

   I also skimmed the repeated model attribution sentences after reading the first one.

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open the main proof for advisory 87 to check the control run, the failure on the shipped binary and the result with just the proposed change. The visible results table already tells me what to look for.
