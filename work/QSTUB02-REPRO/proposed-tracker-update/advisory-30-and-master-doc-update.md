# Proposed Tracker Updates for Advisory 30 (QSTUB-02) and docs/qemu-upstream-master-2026-12-10.md

## 1. Correction to docs/qemu-upstream-master-2026-12-10.md (Section 2a, row 11326c)

The 10 Dec working note listed '11326c, reentrant-unplug UAF (its main item)' under Section 2a ('Already fixed in QEMU master (no upstream action)') citing commit 4862d2c951 ('keep a reference to the device while SCRIPTS execute', v11.0.0).

Line-by-line inspection of QEMU master 20c0565dea3cafee2ac9f1e9e28b4ee2b1df7746 (v11.2.0-rc4, 13 Dec 2026) shows 4862d2c95104d9fd0430cc003c205094f8ada1f9 (Paolo Bonzini, 2026-03-27, resolving GitLab #3090 / CVE-2024-6519, backported to v10.2.3 and v10.0.10) is incomplete:
- object_ref(s) keeps the LSIState allocation alive across lsi_execute_script(), preventing the immediate free of LSIState *s that affected QEMU 9.0.2.
- However, when SCRIPTS I/O with LSI_DMODE_DIOM (lsi_mem_write() -> address_space_write(&s->pci_io_as, ...)) writes to a synchronous PCI unplug port (xen-platform port 0x10 UNPLUG_IDE_SCSI_DISKS or PIIX4/ICH9 ACPI PCI hotplug port 0xae08 PCI_EJ_BASE), object_unparent() immediately executes device_set_realized(false) (hw/core/qdev.c:604-619) -> pci_qdev_unrealize() (hw/pci/pci.c:1509-1525) while lsi_execute_script() is still on the stack.
- lsi_scsi_exit() (hw/scsi/lsi53c895a.c:2316-2322) destroys s->pci_io_as and calls timer_free(s->scripts_timer) without calling lsi_stop_script(s) or setting s->scripts_timer = NULL.
- do_pci_unregister_device() (hw/pci/pci.c:1249-1265) calls pci_config_free(pci_dev) (freeing pci_dev->config) and address_space_destroy(&pci_dev->bus_master_as).
- When control unwinds to lsi_memcpy() or lsi_execute_script(), s->istat1 & LSI_ISTAT1_SRUN remains set. Under LSI_DCNTL_SSM (single-step mode), lsi_script_dma_interrupt() -> lsi_set_irq() -> pci_intx() reads freed pci_dev->config + PCI_INTERRUPT_PIN. Otherwise, read_dword() reads zeroed dwords from destroyed bus_master_as until insn_processed > LSI_MAX_INSN (10000) and calls lsi_scripts_timer_start() -> timer_mod(s->scripts_timer, ...) on the freed QEMUTimer.
- Minimal fix prepared and compile/checkpatch/qtest-regression verified in patch/0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch (applies cleanly to both master 20c0565dea3c and v11.1.3 005c61c0ef).

## 2. Refinement to Advisory 30 (QSTUB-02)

- Upstream QEMU boundary: Advisory 30 rated QSTUB-02 HIGH upstream, but in QEMU 11.2 TypeInfo security annotations (docs/system/security.rst, hw/scsi/lsi53c895a.c:2340-2385), lsi53c895a and lsi53c810 intentionally omit .secure = true (see also GitLab #3090). Upstream QEMU classifies lsi53c895a outside its supported virtualization CVE boundary.
- Qubes R4.3 and R4.4 stubdomain exposure:
  - qubes-vmm-xen-stubdom-linux builds lsi53c895a and xen-platform into qemu-system-i386 on both release4.3 (v4.3.4/v4.3.5, QEMU 9.0.2, lacking 4862d2c95104) and main (v4.4.0, commit 72474b9, QEMU 11.1.3, which has 4862d2c95104 and still has the post-unrealize UAF).
  - qubes-vmm-xen patch 1008-libxl-Force-emulating-readonly-disks-as-SCSI.patch adds -device lsi53c895a only when an HVM has a non-CDROM disk with vdev starting with sd or !readwrite.
  - In qubes-core-admin (qubes/vm/appvm.py:55-83, standalonevm.py:33-63), root (xvda), private (xvdb), and volatile (xvdc) all have rw: True; only kernel (xvdd) has rw: False. Therefore, a kernel='' HVM without an extra read-only disk does NOT instantiate lsi53c895a at all (confirmed in live stubdom dm-argv logs). Default Linux HVMs with a dom0-managed kernel instantiate lsi53c895a for xvdd, but the dom0-supplied guest kernel unplugs it at early boot in xen_unplug_emulated_devices() (arch/x86/xen/platform-pci-unplug.c:135-177) before untrusted userspace runs.
  - Runtime guest reachability in Qubes requires a non-default HVM that both attaches a read-only/SCSI disk (such as qvm-block attach -o read-only=yes on a kernel='' HVM, or xvdd with xen_emul_unplug=never) and runs a guest kernel that has not unplugged emulated disks, affecting only that qube's own isolated PV stubdomain (<qube>-dm).
