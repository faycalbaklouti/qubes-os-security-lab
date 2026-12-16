# Council FINDINGS-EXP-U39-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 26 cuts applied, 0 not found | - | - | 51 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U39-A2/round-1/cut-docs-prose.patch` (26 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The next qube that gets the device receives no interrupts from it, so the device doesn't work there." WITH "Without interrupts, the device doesn't work in the next qube."
- DELETE "The tested USB controller has both."
- REPLACE "To see whether a device has both MSI and MSI-X, run the command below with its address from that list." WITH "Check for both MSI and MSI-X using the address from that list."
- REPLACE "One line with `MSI:` and one with `MSI-X:` mean that the device has both." WITH "Look for both `MSI:` and `MSI-X:`."
- REPLACE "The Xen report describes the bug, the reproducer and what a fix has to do, without a patch." WITH "The Xen report describes the bug, reproducer and required fix."
- REPLACE "The first pass read 15 files with 17,979 lines, line by line." WITH "The first pass reviewed all 17,979 lines across 15 files."
- REPLACE "Verification: a source re-check on `staging` and a line-by-line review of the logs of the first pass, without new runs" WITH "Verification: rechecked `staging` and reviewed every line of the first pass logs without new runs"
- REPLACE "The source review of the first pass found no flaw in the following parts. Verification didn't re-check this list." WITH "The first source review found no flaws here. Verification didn't repeat these checks."
- REPLACE "This audit sends no reports of ordinary bugs for now, so the four stay in this tracker." WITH "For now, all four remain in this tracker with the other ordinary bugs."
- REPLACE "These runs from 14 December 2026 show the bug of the [main proof](../README.md) from the side of a device model." WITH "The 14 December 2026 runs show the [same bug](../README.md) from a device model."
- REPLACE "The effect that matters is the one in the main proof: the next guest that gets the device has no MSI-X." WITH "The main proof shows that the next guest loses MSI-X."
- REPLACE "These runs from 14 December 2026 came before the race was shown to crash the host." WITH "These runs took place on 14 December 2026."
- REPLACE "In `traces/01` the guest-driven part starts but prints no result line, so the stock debug numbers of that part come from `traces/05`." WITH "The guest-driven test starts in `traces/01` but prints no result, so the stock debug figures come from `traces/05`."
- DELETE "The effect is that nobody can pass the device through again until reboot."
- REPLACE "Traces `03` and `04` come from a combined run with three parts. Only part 3 is about this bug." WITH "Only part 3 of the three-part run in traces `03` and `04` concerns this bug."
- REPLACE "The logs are unchanged apart from this replacement: lab paths became `/root/lab/`." WITH "Only lab paths changed, to `/root/lab/`."
- REPLACE "The logs are unchanged apart from this replacement: the check script got a plain name (`maskall_leak.py`)." WITH "Only the check script's name changed, to `maskall_leak.py`."
- REPLACE "The logs are unchanged apart from replaced internal names." WITH "Only internal names changed."
- REPLACE "The log of the prototype debug run ends without the return code line of the test domain. It shows only that the host stayed up." WITH "The prototype debug log confirms only that the host stayed up. It lacks the test domain's return code."
- REPLACE "Two checks are missing when a device model binds a passed-through interrupt of its guest as MSI, and each can crash the host:" WITH "Xen misses two checks when a device model binds a guest's passed-through interrupt as MSI:"
- REPLACE "One possible reason is that dom0 keeps the legacy interrupt of the device bound, but that wasn't checked." WITH "Dom0 may still hold the device's legacy interrupt, but that wasn't checked."
- REPLACE "With the default basic IOMMU quarantine, Xen clears physical page 0 the second time a device with an RMRR is deassigned." WITH "This happens with the default basic IOMMU quarantine."
- REPLACE "A device gets deassigned whenever the qube that holds it stops, so this can happen in normal use, for example when a qube with a USB controller that has an RMRR stops twice." WITH "Stopping a qube deassigns its devices, so stopping one with an RMRR USB controller twice can trigger this in normal use."
- REPLACE "So the runs used the quarantine mode the build defaults to, which is basic, the shipped default." WITH "The runs therefore used basic quarantine, the default on both the test builds and the shipped hypervisor."
- REPLACE "The source ID (SID) names the device that may use an entry." WITH "The source ID (SID) identifies the permitted device."
- REPLACE "The requesting device is an emulated NEC xHCI (`00:05.0`) of the test guest. The dom0 device is an MSI-only device at `00:06.0`." WITH "The test guest requests MSI from an emulated NEC xHCI (`00:05.0`). The dom0 device at `00:06.0` supports only MSI."

### Reader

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
