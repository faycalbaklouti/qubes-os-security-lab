1. This documents eleven bugs in how Xen handles interrupts and PCI device reassignment. The main new advisory describes how a compromised qube can leave a device unusable by its next owner. The accompanying audit and proof pages distinguish what happened on the shipped Qubes OS hypervisor from what was seen only on test builds or in source code.

2. A compromised HVM qube with a PCI device that supports both MSI and MSI-X can leave the next qube without MSI-X interrupts from that device. In the reported test, the next qube couldn't see its USB tablet. Other findings include host crashes and failed device assignments, with different prerequisites for each.

3. The change adds an advisory, an audit report and supporting proof pages. It records the results of several experimental fixes and corrects earlier assessments of their security impact. It doesn't change Xen or provide a released fix.

4. Xen and Qubes OS classify denial of service differently. The audit separates the three findings that ordinary guests can trigger from those requiring greater privileges, and explains why none meets the Qubes security bulletin threshold. Keeping the earlier unsuccessful tests makes the revised conclusions easier to assess.

5. I'd check three things before merging:

   - Does the main proof for advisory 87 show the failure and recovery described here, including the distinction between a failed assignment and a successful assignment without interrupts?
   - Does the audit consistently distinguish observed effects from predictions? In particular, the VT-d proof says interrupt delivery wasn't tested, and the quarantine proof didn't test the claimed normal-use scenario on the shipped hypervisor.
   - Do all the relative links resolve, especially those to advisories 85 and 86, the main proof for advisory 87 and the raw logs?

6. I would have skimmed these sentences, particularly after encountering them on several proof pages:

   - “The first pass covered all 17,979 lines in 15 files.”
   - “Verification made all eleven `bug:low`.”
   - “KSM was on in the outer host, which can change timing but not these results.”
   - “A Xen Test Framework PV domain played the device model.”
   - “The lab gave it device-model rights over the test guest with `xc_domain_set_target`.”
   - “Linux in an HVM test guest still gets 3 MSI-X vectors on its passed-through e1000e and answers 3 of 3 pings on the prototype release build (`traces/05-regression-patched-release.log`).”
   - “Only internal names changed.”
   - “Lab paths and names became `<lab>` and `lab`.”
   - “The identifiers and keys of the test program use `probe`.”
   - “Models used: finding, the runs on source builds and their test domain by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of those logs by Claude Opus 5.5 and Claude Fable 5.2, runs on the shipped hypervisor, the stub domain test program and its scripts by Claude Opus 5.5, text by Claude Opus 5.5.”

7. There is no collapsed “Testing and verification” section in the supplied text. I would open one if present, primarily to check the shipped-hypervisor results against the experimental builds. Here I'd follow the main proof link in advisory 87 instead.
