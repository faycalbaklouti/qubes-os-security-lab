# Council DOCS-PROOF-QI4-20261221, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 45 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-QI4-20261221/round-1/cut-docs.patch` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a test on upstream Xen this crashed the whole host." WITH "This crashed the whole host on upstream Xen in testing."
- REPLACE "On Qubes OS, that is the stub domain of any HVM qube with a PCI device, such as `sys-net-dm` or `sys-usb-dm` in a default install." WITH "On Qubes OS, this affects stub domains of all HVM qubes with PCI devices, including `sys-net-dm` and `sys-usb-dm` on default installs."
- REPLACE "The attacker has to compromise QEMU first, and no test here shows that step. The test showed only the crash, not code execution in Xen." WITH "The attacker must compromise QEMU first. The test showed a crash, not that initial compromise or code execution in Xen."
- REPLACE "The test booted once on each build." WITH "Each build booted once."
- DELETE "It had device-model rights over the guest, like a stub domain."
- REPLACE "Decisive lines of Trace 48, without and with the patch" WITH "Trace 48: unpatched and patched excerpts"
- REPLACE "Lines 259 and 260 of the same run: the fatal trap." WITH "Fatal trap, lines 259 and 260:"
- REPLACE "What the test ran on" WITH "Test setup"
- REPLACE "The test booted upstream Xen inside a QEMU virtual machine on a Linux KVM host, not on Qubes OS." WITH "Upstream Xen ran in a QEMU VM on a Linux KVM host, not on Qubes OS."
- REPLACE "The test domain had the rights a stub domain has:" WITH "The test domain had stub-domain rights:"
- REPLACE "Its changed lines differ from the upstream diff only in one line break." WITH "Only one line break differs in the changed lines."
- REPLACE "The records show no run that binds a real device's interrupt on a patched build." WITH "No recorded run bound a real device's interrupt on a patched build."
- REPLACE "The test didn't run on Qubes OS, with a real PV stub domain running QEMU, or with a hardware IOMMU: the only IOMMU was an emulated Intel VT-d." WITH "The test used neither Qubes OS, a real PV stub domain running QEMU, nor a hardware IOMMU."
- REPLACE "Each model comes from the record of its step. Where a record names no model, the table says not recorded." WITH "The table lists each step's recorded model or `not recorded`."
- REPLACE "Steps and the model that did each one" WITH "Show models by step"
- REPLACE "21 Dec: a source review of the R4.4 Xen found the same bug again, and a second review matched it to this finding" WITH "21 Dec: a source review found the bug in R4.4 Xen. A second review matched it to this finding"
- REPLACE "21 Dec: written from the records above, then reviewed" WITH "21 Dec: written from the records above"

### Reader

1. This is a proof page for a Xen interrupt-handling bug that lets a compromised stub domain corrupt hypervisor memory. It documents a host crash on upstream Xen and shows that the reference patch prevented it.

2. A compromised QEMU in the stub domain of an HVM qube with a passed-through PCI device can crash the entire host. This includes default Qubes OS installations with `sys-net` and `sys-usb`. The initial QEMU compromise and code execution in Xen weren't demonstrated.

3. The documentation adds the test results, their limitations, the reference patches and the upstream status. The reference patch rejects invalid PCI device and INTx numbers when binding or unbinding interrupts.

4. The existing range check is an assertion that release builds omit. Checking the numbers when Xen receives them prevents it from storing invalid values in the first place.

5. I'd check whether the evidence supports the claim that all Qubes HVM qubes with PCI devices are affected, given the different stub-domain type used in testing. I'd also ask why the linked advisory classifies this as outside the threat model, and whether the patch has been tested with a legitimate hardware interrupt bind.

6. I'd have skimmed or skipped these sentences:

   - “The result is a crash or no crash, so it doesn't depend on timing or memory accounting, which KSM can change.”
   - “Only one line break differs in the changed lines.”
   - “The table lists each step's recorded model or `not recorded`.”
   - “Written with AI assistance: AI models did every step in the table above, Claude Opus 5.5 wrote this page and GPT 6.3 Astra reviewed it, and no person checked it by hand.”

7. There is no “Testing and verification” fold. I'd open “Trace 48: unpatched and patched excerpts” to check that the recorded results support the comparison in the table. The visible test setup and limitations already tell me what the experiment covered.
