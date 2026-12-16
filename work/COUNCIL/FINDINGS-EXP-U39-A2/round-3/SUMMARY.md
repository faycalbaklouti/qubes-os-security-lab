# Council FINDINGS-EXP-U39-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 45 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U39-A2/round-3/cut-docs-prose.patch` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The effect has limits: dom0 could still use the device, and after dom0 handed it back to pciback, a qube got working MSI-X again." WITH "Dom0 could still use the device. After dom0 handed it back to pciback, a qube got working MSI-X again."
- REPLACE "No Xen release has a fix, and no workaround prevents the bug. See the [one observed recovery](#workaround)." WITH "No Xen release has a fix. See the [one observed recovery](#workaround)."
- REPLACE "The device was the emulated NEC xHCI of the outer host, which has MSI and 16 MSI-X vectors." WITH "The outer host's emulated NEC xHCI has MSI and 16 MSI-X vectors."
- REPLACE "Check for both MSI and MSI-X using the address from that list." WITH "Use the address from that list."
- REPLACE "The tested qubes were HVM, like the default `sys-usb` and `sys-net`. To see the mode of a qube, run `qvm-prefs <qube> virt_mode`." WITH "The tested qubes were HVM, like the default `sys-usb` and `sys-net`. Check yours with `qvm-prefs <qube> virt_mode`."
- REPLACE "A test build with one change, `__pci_enable_msi()` returning `-EBUSY` while MSI-X entries are mapped, kept the next qube working in both the control and the attack run." WITH "The single-change build made `__pci_enable_msi()` return `-EBUSY` while MSI-X entries were mapped."
- REPLACE "The first pass reviewed all 17,979 lines in 15 files. None of the 80 Qubes OS patches touches them." WITH "The first pass covered all 17,979 lines in 15 files. No Qubes OS patch touches them."
- REPLACE "The first source review found no flaws here. Verification didn't repeat it." WITH "Only the first source review covered these checks."
- REPLACE "Two checks found no published XSA for any of the eleven. The follow-up checked the XSA list up to XSA-552 for 02, 08 and 09 on 15 December. The first pass checked all eleven against our earlier XSA ledger on 14 December." WITH "Neither check found a published XSA: the 14 December search covered all eleven in our earlier XSA ledger, and the 15 December search covered 02, 08 and 09 through XSA-552."
- REPLACE "The device is an emulated e1000e whose MSI-X table is at MFN `0xfebd0`." WITH "The emulated e1000e has its MSI-X table at MFN `0xfebd0`."
- REPLACE "They also survived 2,500 plus 400 guest-driven MSI-X teardown cycles." WITH "The builds also survived 2,500 plus 400 guest-driven teardown cycles."
- REPLACE "The runs triggered the error from dom0 with an MSI-X map request while memory decoding was off." WITH "An MSI-X map request from dom0 triggered the error."
- DELETE "These runs used dom0."
- REPLACE "The AMD logs also contain an attempt at the [page 0 quarantine bug](../xenproject__xen__quarantine-mfn0-wipe/README.md), which Xen's rejection of the IVMD made meaningless." WITH "The AMD logs also cover the [page 0 quarantine bug](../xenproject__xen__quarantine-mfn0-wipe/README.md), but Xen rejected the IVMD before the test could run."
- REPLACE "The prototype debug log shows the host stayed up but gives no test domain return code." WITH "The prototype debug log gives no test domain return code."
- REPLACE "Xen misses two checks when a device model binds a guest's passed-through interrupt as MSI:" WITH "When a device model binds a guest's passed-through interrupt as MSI:"
- REPLACE "In the runs below, the start of page 0 (the BIOS interrupt vector table) was intact after the first deassign and all zeros after the second, on stock source builds in debug and release." WITH "On stock debug and release source builds, the start of page 0 (the BIOS interrupt vector table) was intact after the first deassign and all zeros after the second."
- REPLACE "Builds with a prototype change kept it intact through three deassigns." WITH "Prototype builds kept it intact through three deassigns."
- REPLACE "An entry's source ID (SID) identifies the permitted device. In the shipped runs, `00fa` is the dom0 device and `0088` the xHCI. In the source-build runs, they are `0030` and `0028`." WITH "The source ID (SID) identifies the permitted device. The dom0 and xHCI SIDs were `00fa` and `0088` on the shipped hypervisor, `0030` and `0028` on source builds."

### Reader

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
