1. This advisory covers a Xen lock leak that can prevent anyone from shutting down qubes on Qubes R4.3, an interrupt handling bug, and 16 smaller hypervisor and boot loader bugs. The interrupt bug crashed upstream Xen in a test, but its security impact on Qubes remains unproven.

2. Any qube allowed to start disposables can exhaust the host's domain IDs. The next failed start leaves Xen holding a lock, and nobody can stop, pause or unpause qubes until a hard power-off. Separately, a compromised device-model stubdomain for a qube with PCI passthrough can supply invalid interrupt parameters that cause Xen to write outside its interrupt table.

3. The lock fix releases the lock on all three domain creation errors. The interrupt fix validates the supplied values before binding or unbinding interrupts. The remaining patches address processor emulation, memory translation, device handling and boot loader errors.

4. Releasing the lock preserves Qubes' intentional policy of never reusing domain IDs. The interrupt checks follow an existing Xen interface and enforce bounds that previously disappeared in release builds.

5. I'd check whether the lock test confirmed that existing qubes could still be stopped, paused and unpaused after domain creation failed. I'd also ask which interrupt claims have been verified on a Qubes host with an IOMMU. The separate `Upstream` and `Workaround` rows near the top appear to have fallen outside the status table. I'd check the rendered page before merging.

6. I would have skimmed or skipped these sentences:

   - “This is the same boundary as [Advisory 00a][a00a] and [qubes-issues#11325][i11325].”
   - “The `INVEPT` bug dates to `8eb2235599` (2015) and remains in `staging`.”
   - “The audit covered all `74,295` lines of these Qubes `xen-4.19.6-7` components: `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4` and `libxenguest`.”
   - “It also covered all 10 boot and hypervisor packaging repositories.”
   - “`xen-hypervisor-4.19.6-7.fc41` was then in `current-testing` and `security-testing`.”
   - “As of 18 December 2026, the submission records show no reply from the Xen security team or xen-devel to the interrupt report.”

7. There is no collapsed “Testing and verification” section. I would read the visible “Fix and how it was tested” section and open “Results, proof files and rerun command” to see which results came from a running hypervisor and which came from harnesses.
