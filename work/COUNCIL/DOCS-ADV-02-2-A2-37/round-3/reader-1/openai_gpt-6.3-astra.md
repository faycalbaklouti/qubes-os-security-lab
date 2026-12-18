1. This advisory covers a Xen lock leak that can freeze qube management on Qubes R4.3, a missing interrupt bounds check, and 16 other hypervisor and boot bugs. It explains which failures were reproduced, what users can do until fixes ship, and why none qualified for a Qubes security bulletin.

2. Any qube allowed to start disposables can exhaust the available domain IDs. The next failed start leaves Xen holding a lock, so users cannot stop, pause or resume qubes without powering off the machine. A compromised PCI device-model stubdomain can also write beyond an interrupt table. That crashed upstream Xen in testing, but the crash was not demonstrated on Qubes.

3. The patches release the domain-control lock on all three error paths and validate interrupt parameters before Xen uses them. The remaining patches address emulation, memory management, interrupt handling, boot loaders and image loading.

4. Releasing the lock preserves Qubes’ deliberate policy of never reusing domain IDs while allowing existing qubes to remain manageable. The interrupt fix follows an existing Xen validation rule because the current assertions disappear in release builds.

5. I’d check whether the lock fix lets users stop and pause existing qubes after ID exhaustion, and whether ordinary PCI passthrough still works with the new checks. I’d also ask which finding produced the NULL-pointer crash in the control-flow section. The earlier interrupt trace describes a different fault. Finally, does the `xl list` example need to say explicitly that it cannot show the highest ID ever allocated if that qube has stopped?

6. I would have skimmed these sentences:

   > This is the same boundary as [Advisory 00a][a00a] and [qubes-issues#11325][i11325].

   > The bug is in the same class as XSA-428 ([QSB-088](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt)) and XSA-506 / QSB-116.

   > The audit reviewed `74,295` lines of Qubes's `xen-4.19.6-7` line by line: `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4` and `libxenguest`.

   > It also covered all 10 boot and hypervisor packaging repositories.

   > The GRUB mail's message ID is `<email>`.

   > As of 18 December 2026, the submission records show no reply from the Xen security team or xen-devel to the interrupt report.

   > Models used: finding by a model the records don't name, review by Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, patches by a model the records don't name, text by Claude Opus 5.5.

7. There is no collapsed “Testing and verification” section. I’d read the visible “Fix and how it was tested” section and open “Results, proof files and rerun command” to check which results came from a running hypervisor and which came from harnesses. That distinction matters particularly for the interrupt bug.
