1. This documents eleven bugs in how Xen manages interrupts and memory mappings for PCI devices assigned to guests. Three qualify as security issues under Xen's rules, but none meets the Qubes OS security bulletin threshold. The advisory focuses on a compromised qube leaving a device unusable for its next owner.

2. A compromised HVM qube with a PCI device that supports both MSI and MSI-X can leave the next qube without working interrupts from that device. In the reported test, the next qube couldn't see its USB tablet. Other findings include host crashes and device assignment failures, with different prerequisites.

3. The change adds an advisory, an audit report and seven supporting proof pages. It records which effects were reproduced on the shipped hypervisor, which appeared only on source builds and which were inferred from source. It doesn't change Xen or provide a released fix.

4. The authors distinguish Xen's security rules from the Qubes OS threat model and preserve earlier experiments that didn't establish the originally claimed impact. That explains why three findings warrant Xen reports while the others stay in the tracker. Why these particular documents are bundled together is not stated.

5. Before merging, I'd ask:

   - Does “All eleven are in the hypervisor of Qubes OS 4.3.2” mean the relevant code is present, or that all eleven effects were demonstrated? The results table supports only the former.
   - How does “No workaround was tested” square with the documented recovery through dom0 and pciback? Was that recovery observed once or verified as a repeatable workaround?
   - Does the evidence distinguish the assignment failure from the loss of interrupts after successful reassignment? The advisory describes both outcomes for the same device.
   - Do the linked proofs support the current classifications, particularly where the initial assessment changed?
   - Does “None of the eleven appears in a published XSA” reflect the different dates and sources used for the duplicate checks?

6. I skimmed these sentences, particularly where the same information appeared on several pages:

   > See the [proof][proof], the [earlier runs from a device model][wp] and the [audit notes][notes].

   > Without interrupts, the device doesn't work in the next qube.

   > The Xen report describes the bug, reproducer and required fix.

   > The first pass reviewed all 17,979 lines across 15 files.

   > Verification made all eleven `bug:low`.

   > These runs took place on 14 December 2026.

   > Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit.

   > Nested under QEMU Q35 with KVM and emulated Intel VT-d.

   > KSM was on in the outer host, which can change timing but not these results.

   > A Xen Test Framework PV domain played the device model.

   > The logs are unchanged apart from replaced internal names.

   > Lab paths and names became `<lab>` and `lab`.

   > The identifiers and keys of the test program use `probe`.

   > Only internal names changed.

   > Only lab paths changed, to `/root/lab/`.

   > Only the check script's name changed, to `maskall_leak.py`.

   > Written with AI assistance.

   I also skimmed the repeated model attribution sentences. For example:

   > Models used: finding, the runs on source builds and their test domain by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of those logs by Claude Opus 5.5 and Claude Fable 5.2, runs on the shipped hypervisor, the stub domain test program and its scripts by Claude Opus 5.5, text by Claude Opus 5.5.

7. There is no “Testing and verification” section to open in the supplied text. I would open one to check the shipped results against the prototype results and understand the recovery limitations. The visible results tables already answer most of my other verification questions.
