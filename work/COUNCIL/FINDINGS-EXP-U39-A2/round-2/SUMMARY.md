# Council FINDINGS-EXP-U39-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 55 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U39-A2/round-2/cut-docs-prose.patch` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The [Workaround](#workaround) section gives the one recovery the tests showed." WITH "See the [one observed recovery](#workaround)."
- REPLACE "Only the device that the attacking qube held is affected, and only if it has both MSI and MSI-X." WITH "Only the attacking qube's device is affected, and only if it supports both MSI and MSI-X."
- REPLACE "One run showed a recovery after an attack. In that run, dom0 took the device and then handed it back to pciback, and `sys-usb` then started with the device and got MSI-X interrupts" WITH "In one recovery after an attack, dom0 took the device and handed it back to pciback. `sys-usb` then started with the device and got MSI-X interrupts"
- REPLACE "The faulty code of all eleven is in the hypervisor of Qubes OS 4.3.2 and in upstream Xen." WITH "All eleven defects are in both the Qubes OS 4.3.2 hypervisor and upstream Xen."
- REPLACE "Their bug reports for Xen are written without patches and not yet sent." WITH "The three Xen reports are drafted without patches and unsent."
- REPLACE "The first pass reviewed all 17,979 lines across 15 files." WITH "The first pass reviewed all 17,979 lines in 15 files."
- REPLACE "The follow-up found paths from a plain guest for 02, 08 and 09, which advisories 85 to 87 describe." WITH "The follow-up confirmed guest access to 02, 08 and 09 (advisories 85 to 87)."
- REPLACE "Xen rejected the `iommu=` option of the 06 runs, so they used the quarantine mode the build defaults to. That is also the shipped default." WITH "Xen rejected the `iommu=` option in 06, so the runs used the build's default quarantine mode, also the shipped default."
- REPLACE "The first source review found no flaws here. Verification didn't repeat these checks." WITH "The first source review found no flaws here. Verification didn't repeat it."
- REPLACE "None of the eleven appears in a published XSA, by two checks." WITH "Two checks found no published XSA for any of the eleven."
- DELETE "On stock builds the write test went from a fault to a successful write."
- DELETE "The prototype change for this bug refuses MSI while MSI-X entries are mapped."
- REPLACE "The prototype builds, which include a change that frees MSI descriptors after an RCU grace period, passed the same runs and a network regression check." WITH "The prototype builds defer freeing MSI descriptors until after an RCU grace period. They passed the same runs and a network regression check."
- REPLACE "The later runs in the [main proof](../README.md) crashed the shipped hypervisor" WITH "Later runs in the [main proof](../README.md) crashed the shipped hypervisor"
- REPLACE "Only part 3 of the three-part run in traces `03` and `04` concerns this bug." WITH "Only part 3 of traces `03` and `04` concerns this bug."
- REPLACE "The prototype debug log confirms only that the host stayed up. It lacks the test domain's return code." WITH "The prototype debug log shows the host stayed up but gives no test domain return code."
- REPLACE "On the shipped Qubes OS 4.3.2 hypervisor, Xen refused the bind with `-EBUSY` in all three tries, so the crash wasn't reached there." WITH "On the shipped Qubes OS 4.3.2 hypervisor, Xen refused all three binds with `-EBUSY` instead of crashing."
- REPLACE "The mask state was the same before and after on both builds, so that check shows nothing either way." WITH "The mask state didn't change on either build, so the check was inconclusive."
- REPLACE "This happens with the default basic IOMMU quarantine." WITH "Basic IOMMU quarantine is the default."
- REPLACE "Stopping a qube deassigns its devices, so stopping one with an RMRR USB controller twice can trigger this in normal use." WITH "Stopping a qube with an RMRR USB controller twice can trigger this in normal use."
- REPLACE "Whether firmware paths that read page 0 later still work (for example legacy BIOS resume) wasn't tested." WITH "Firmware that later reads page 0, such as legacy BIOS resume, wasn't tested."
- REPLACE "In the runs below, the live entry of a dom0 device took the source ID of the requesting device." WITH "In these runs, a dom0 device's live entry took the requesting device's source ID."
- REPLACE "The source ID (SID) of an entry identifies the device allowed to use it." WITH "An entry's source ID (SID) identifies the permitted device."
- REPLACE "for the classification under Xen's own rules." WITH "for Xen's classification."

### Reader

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
