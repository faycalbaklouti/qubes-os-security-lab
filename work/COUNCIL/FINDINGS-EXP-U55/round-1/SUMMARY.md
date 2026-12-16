# Council FINDINGS-EXP-U55, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 28 cuts applied, 0 not found | - | - | 59 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U55/round-1/cut-docs-prose.patch` (28 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A bug report for the Xen Project, without a patch, is written and not sent yet." WITH "Xen bug report written without a patch, not yet sent."
- REPLACE "Xen stops with a general protection fault, and every qube on the machine stops with it. Unsaved work in all qubes is lost." WITH "Xen stops with a general protection fault. All qubes stop and lose unsaved work."
- DELETE "The attacker needs root in a qube that holds an MSI-X device and has two or more vCPUs."
- REPLACE "On a default installation, `sys-net` and `sys-usb` are such qubes. They handle untrusted network traffic and USB devices, and Qubes OS assumes that they can be compromised." WITH "Qubes OS assumes the default `sys-net` and `sys-usb` can be compromised because they handle untrusted network traffic and USB devices."
- REPLACE "Both crashes show the same fault on the Xen console. From run 1:" WITH "Both runs show the same Xen fault. From run 1:"
- DELETE ", and no Xen release has a fix yet"
- REPLACE "No workaround was tested. An idea that also wasn't tested:" WITH "No workaround was tested. One possibility:"
- REPLACE "A bug report for the Xen Project describes the bug, the reproducer and what a fix has to do. It has no patch, as the Xen Project asked, and it is written but not sent yet." WITH "The unsent Xen report describes the bug, reproducer and required fix. It omits the patch at Xen's request."
- DELETE "This page adds the live proof."
- REPLACE "The old guest can stop and restart the interrupt delivery of the device for its new owner at will, and it can read one mask bit per vector." WITH "The old guest can stop and restart the new owner's device interrupts at will and read one mask bit per vector."
- REPLACE "In the test, dom0 didn't see a USB tablet that was plugged in while the interrupt of its USB controller was masked. It saw the tablet as soon as the old guest unmasked the interrupt." WITH "In the test, dom0 detected a newly plugged-in USB tablet only when the old guest unmasked the controller's interrupt."
- REPLACE "Shut the domain down first, and then give the device away." WITH "Shut down the domain before reassigning the device."
- REPLACE "An earlier audit had found both bugs, but its verification saw no live effect and downgraded them. This audit showed both effects, first on Xen built from source and then on the shipped binary in a Qubes OS test system." WITH "An earlier audit downgraded both bugs after observing no live effect. This audit reproduced both on source builds, then on the shipped Qubes OS hypervisor."
- DELETE "The audited code:"
- REPLACE "Crash runs on the shared bare-metal hosts were skipped, so real hardware wasn't tested." WITH "Neither shared bare-metal host was crash-tested."
- REPLACE "They aren't published, because the unassisted runs show the same crash without help." WITH "They aren't published because the unassisted runs show the same crash."
- REPLACE "The first pass named a possible use-after-free after the free. Only the crash was shown." WITH "The first pass suggested a use-after-free. Only the crash was shown."
- REPLACE "These results come from the source reading of the first pass, at the line numbers of Xen 4.19.6. The verification re-checked only domain teardown, and found the reference count fix listed last." WITH "The first pass reviewed Xen 4.19.6 source. Verification rechecked only domain teardown and found the reference count fix listed last."
- REPLACE "No earlier report to the Xen Project covers either bug. No published XSA covers them either:" WITH "Neither bug appears in an earlier Xen report or published XSA:"
- DELETE "Xen was built from source here, so these runs show the behaviour of the code, not of the shipped binary."
- REPLACE "The `-serial.log` file next to each log has the full Xen console." WITH "Each `-serial.log` contains the full Xen console."
- REPLACE "The suffix `dbg` marks a debug build and `rel` a release build." WITH "The suffixes `dbg` and `rel` mean debug and release."
- REPLACE "This isn't a Qubes OS dom0, and the device model was QEMU in dom0, not a stub domain." WITH "QEMU ran in dom0, not in a stub domain."
- REPLACE "The old owner was the default `sys-usb`, and the device was the USB controller that Qubes OS had given it." WITH "The default `sys-usb` initially owned the USB controller."
- REPLACE "The first pass of the audit showed the same effect with a second HVM guest as the new owner, on Xen built from source, and showed that a prototype fix stops it." WITH "On source builds, the first pass reproduced the effect with a second HVM guest as the new owner. A prototype fix stopped it."
- DELETE "In the run below the new owner was dom0."
- REPLACE "The source suggests a use-after-free, but it wasn't run." WITH "The source suggests a use-after-free."
- REPLACE "The [main runs](../README.md) of this folder used the shipped binary, with dom0 as the new owner." WITH "The [main runs](../README.md) used the shipped binary with dom0 as the new owner."

### Reader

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
