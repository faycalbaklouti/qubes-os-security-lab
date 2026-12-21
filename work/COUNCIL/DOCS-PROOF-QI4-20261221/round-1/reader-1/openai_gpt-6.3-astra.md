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
