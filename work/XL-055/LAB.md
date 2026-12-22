# XL-055 Lab Verification Report

skills loaded: `clear-human-communication`, `qubes-description-quality` 2026-12-21T20:32Z

Tested leads from `R/XV-R01/VERIFY.md` (`R/XF44-0147-R/FINDINGS.md`): `X44-0147R-02`, `X44-0147R-04`, and `X44-0147R-06` on tree `r44` (`RELEASE-4.22.0` `d45d5687f1` plus 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). No fix was written in this lane.

## Common Lab Setup and Differences from Bare-Metal Qubes OS

Stock `xenlab` VMs boot without an IOMMU (`I/O virtualisation disabled`) and expose only virtio-pci devices (MSI-X only, no MSI capability). Because all three leads require PCI passthrough with MSI and MSI-X capabilities and VT-d interrupt remapping, every run booted a private nested KVM VM on `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`) from a throwaway qcow2 overlay backed read-only by `/srv/qubes-lab/xenlab/images/xen44.qcow2` (`sha512` `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`) with:

- QEMU 8.2.2 `-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -global ICH9-LPC.noreboot=true -cpu host,+vmx,+invtsc -smp 4 -m 8192 -mem-prealloc`
- `-device intel-iommu,intremap=on,caching-mode=on,snoop-control=on` and Xen `iommu=force,verbose` (`I/O virtualisation enabled`, `Interrupt remapping enabled`)
- Emulated PCIe test endpoints on `pcie.0`: `00:04.0` Intel 82574L `e1000e` (MSI + MSI-X, PM v2 `NoSoftRst-`, `FLReset-`), `00:05.0` NEC `nec-usb-xhci` (MSI + MSI-X, QMP `usb-tablet` hotplug interrupt source, `FLReset-`), and `00:06.0` Intel 82576 `igb` (MSI `Maskable+` + MSI-X, PM v2 `NoSoftRst-`, `FLReset+`)

Differences from a bare-metal Qubes OS 4.4 / 4.3 machine that matter for these results:

1. Xen runs nested under KVM with emulated Intel VT-d and QEMU emulated PCI endpoints rather than physical PCIe hardware. In particular, QEMU's `e1000e` and `igb` advertise `NoSoftRst-` in PMCSR but do not clear `PCI_COMMAND` on a `D3hot -> D0` transition; real PCIe hardware with `NoSoftRst-` resets `PCI_COMMAND` to 0 on `D3hot -> D0`.
2. Dom0 is Debian 13.8 (`6.12.122+deb13-amd64`, `xen-pciback` module) with `xl`/`libxl` and `qemu-xen-4.22.0` (`0edeb44c093b`) running in dom0 rather than Qubes Fedora dom0 with `libvirt`/`qubesd` and a PV64 Linux stub domain running QEMU. Stubdom `xen-pciback` config-write filtering was tested separately with a live PV64 `xen-pcifront` domain using `allow_interrupt_control` (`permissive=0` and `permissive=1`).
3. Xen was built with Debian `gcc 14.2.0` rather than Fedora `gcc 14.3.1` (`rpm -q xen-hypervisor` is N/A on Debian 13 dom0; `xl info` and `build_id` identify each hypervisor binary).

KSM state across every host and boot:

- Lab host `aws` (`843bd23c-1911-4b25-977e-80b053fa9928`): `/sys/kernel/mm/ksm/run` = `0`, QEMU `mem-merge=off`.
- Every nested dom0 boot (all `boot_id` values listed per lead below): `/sys/kernel/mm/ksm/run` = `0`.

---

## X44-0147R-02 (`xen/arch/x86/msi.c:1278` - locking mismatch on `pdev->msi_list`)

LAB X44-0147R-02: reproduced

### Summary

Confirmed the exact lock-set disjointness and deterministic `find_msi_entry()` assertion predicted in `R/XV-R01/VERIFY.md` across 3 Phase A observation cycles and 3 Phase B assertion boots on `xen44` debug (`Xen 4.22.0`).

- Mutators on the `PHYSDEVOP_map_pirq` path (`msix_capability_init`, `msi_capability_init`, and the `map_domain_pirq()` error-path `msi_free_irq()` at `irq.c:2284`) mutate `pdev->msi_list` with `pcidevs=0, pci_lock=1, event_lock=1`.
- Walkers (`pci_msi_conf_write_intercept` -> `find_msi_entry` and `pci_restore_msi_state`) walk `pdev->msi_list` with `pcidevs=1, pci_lock=0, event_lock=0`. A PV64 `xen-pcifront` domain with `permissive=0, allow_interrupt_control=1` directly reaches `pci_msi_conf_write_intercept` with `pcidevs=1, pci_lock=0, event_lock=0` by writing the device's MSI-X control register.
- Adding `VERIFY.md`'s check `ASSERT(rw_is_locked(&dev->domain->pci_lock) && rw_is_write_locked(&dev->domain->event_lock))` inside `find_msi_entry()` (scoped to guest-assigned test devices `0 < domid < DOMID_FIRST_RESERVED`) fires immediately on the first config-space write walk in 3/3 boots.

### Where it ran, versions, and KSM state

- Host: `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, `ksm/run=0`), nested VM `x02-dbg` (`xen44` debug, `mem-merge=off`).
- Stock `xen44` debug base (`stock_dom0_boot_id=a348e0cb-87ac-40a2-a895-0e5f8b4ece20`, `ksm/run=0`): `xen_version: 4.22.0`, `cc_compiler: gcc (Debian 14.2.0-19) 14.2.0`, `build_id: 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `virt_caps: pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`.
- Phase A diagnostic-logging debug build (`phaseA_dom0_boot_id=b1fc816a-f113-4c8c-9b4f-70a87e61ebef`, `ksm/run=0`): `build_id: 6c1014dc2466d4eddf751d1c5cf824c0041b9600` (read-only `XL055_LOCK` printks in `xen/arch/x86/msi.c` via `scripts/x02_lockdiag.py log`).
- Phase B lock-assertion debug build (`build_id: a3b84055515e8ad1ec6a3e962d73160bf2772ba5`, `scripts/x02_lockdiag.py assert` scoped to `0 < domain_id < 32752`): 3 boots (`48e30c1e-60da-4137-8600-bade0cdd04c8`, `72b3fbdf-37bd-491d-bba4-ae32b0d9cfa6`, `f22472d4-ce53-4056-995e-c17b26eeb90c`, all `ksm/run=0`).
- Xen command line: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force,verbose`.
- Raw logs: `logs/x02-lockdiag.log`, `logs/x02-lockdiag-serial.log`, `logs/x02-lockdiag.info`.

### Commands (to reproduce and to test a fix)

```bash
# On aws (with R=/srv/qubes-lab/runs/completion-20261212/XL-055):
mkdir -p /tmp/xl055-vm
cp $R/scripts/{boot.sh,stop.sh,qmp_cmd.py,restore_msi.c,x02_lockdiag.py,x02_map_probe.py,run_x02.sh} /tmp/xl055-vm/
/tmp/xl055-vm/run_x02.sh x02-dbg 22554

# To verify a candidate fix that unifies locking between physdev_map_pirq and
# pci_conf_write_intercept / pci_restore_msi_state:
# Apply the fix patch to /usr/src/xen-4.22.0/ before x02_lockdiag.py log/assert;
# post-fix, XL055_LOCK must show a common lock held across all mutator and walker
# sites, and Phase B with the corresponding lock assertion in find_msi_entry()
# must pass without panicking while normal HVM xHCI interrupts keep working.
```

### Decisive lines (verbatim)

From `logs/x02-lockdiag.log` (Phase A Run 1; identical lock masks in Runs 2 and 3):

```text
Run 1: hvm02 domid=1, probing physdev_map_pirq error path with inuse_irq=25 on 00:04.0
xc_physdev_map_pirq_msi(d1, irq=25, devfn=0x20, MSI) rc=-1 errno=16 pirq=-1
PHYSDEVOP_restore_msi(00:05.0) rc=0 errno=0 (Success)
[2026-12-21 21:54:20] PV02_PCIFRONT_WRITES_DONE
(XEN) [   13.168536] XL055_LOCK site=msix_capability_init sbdf=0000:00:05.0 dom=1 pcidevs=0 pci_lock=1 event_lock=1
(XEN) [   17.146645] XL055_LOCK site=msi_capability_init sbdf=0000:00:04.0 dom=1 pcidevs=0 pci_lock=1 event_lock=1
(XEN) [   17.149233] XL055_LOCK site=msi_free_irq sbdf=0000:00:04.0 dom=1 pcidevs=0 pci_lock=1 event_lock=1
(XEN) [   17.158619] XL055_LOCK site=pci_restore_msi_state sbdf=0000:00:05.0 dom=1 pcidevs=1 pci_lock=0 event_lock=0
(XEN) [   17.168520] XL055_LOCK site=pci_msi_conf_write_intercept sbdf=0000:00:05.0 dom=1 pcidevs=1 pci_lock=0 event_lock=0
(XEN) [   21.222101] XL055_LOCK site=pci_msi_conf_write_intercept sbdf=0000:00:06.0 dom=2 pcidevs=1 pci_lock=0 event_lock=0
(XEN) [   26.584834] XL055_LOCK site=msi_free_irq sbdf=0000:00:05.0 dom=1 pcidevs=1 pci_lock=0 event_lock=1
```

From `logs/x02-lockdiag-serial.log` (Phase B Run 1; identical assertion in Runs 2 and 3):

```text
(XEN) [   10.351818] XL055_LOCK site=pci_msi_conf_write_intercept sbdf=0000:00:05.0 dom=1 pcidevs=1 pci_lock=0 event_lock=0
(XEN) [   10.353569] XL055_LOCK site=find_msi_entry sbdf=0000:00:05.0 dom=1 pcidevs=1 pci_lock=0 event_lock=0
(XEN) [   10.355126] Assertion 'rw_is_locked(&dev->domain->pci_lock) && rw_is_write_locked(&dev->domain->event_lock)' failed at /usr/src/xen-4.22.0/xen/arch/x86/msi.c:594
(XEN) [   10.358930] RIP:    e008:[<ffff82d040312c03>] msi.c#find_msi_entry+0x81/0xd0
(XEN) [   12.838435]    [<ffff82d040312c03>] R msi.c#find_msi_entry+0x81/0xd0
(XEN) [   12.839583]    [<ffff82d040314584>] F pci_msi_conf_write_intercept+0x3f/0x1ef
(XEN) [   12.840853]    [<ffff82d04032b01e>] F pci_conf_write_intercept+0x79/0x83
```

### Normal-use check

During Phase A Run 1 (`logs/x02-lockdiag.log`), HVM guest `hvm02` loaded `xhci_pci` on passed-through `00:05.0`, mapped 3 MSI-X vectors, survived `PHYSDEVOP_restore_msi(00:05.0)` (`rc=0`), and delivered 30 real MSI-X interrupts when a `usb-tablet` was hotplugged via QMP (`INT_POLL: 60: 0 0 -> 60: 30 0 PCI-MSIX-0000:00:04.0 0-edge xhci_hcd`).

### Evidence tier

Live lock-invariant observation and deterministic `find_msi_entry()` assertion on an instrumented `xen44` debug hypervisor (3/3 Phase A cycles + 3/3 Phase B boots). An uninstrumented timing-dependent UAF crash race was not run; crash frequency under uninstrumented scheduling was not measured.

---

## X44-0147R-04 (`xen/arch/x86/msi.c:363,1142` - `host_maskall` fallback skipped when `guest_maskall` set `MASKALL`)

LAB X44-0147R-04: reproduced

### Summary

Both parts of `R/XV-R01/VERIFY.md` were tested live on unmodified stock `xen44` release (`Xen 4.22.0`, `debug=n`, VT-d interrupt remapping enabled):

1. Open reachability question (`xen-pciback` clearing `PCI_COMMAND_MEMORY`, `logs/x04-pciback-reach.log`):
   - Under default stubdom settings (`permissive=0, allow_interrupt_control=1`), a PV64 `xen-pcifront` domain CAN set and clear `PCI_MSIX_FLAGS_MASKALL` (`0x4000`, preserving the read-only Table Size bits: `a2.w=4004`, `92.w=400f`, `72.w=4009`) and CAN write `PMCSR` to transition `D3hot -> D0` (`44.w=0003 -> 0000`, forwarded by `pm_ctrl_write()` -> `pci_set_power_state()` without `pci_restore_state()`).
   - Under `permissive=0`, writing `PCI_COMMAND = 0x0000` calls `pci_disable_device()`, which clears only `PCI_COMMAND_MASTER` (`0x0004`) and leaves `PCI_COMMAND_MEMORY` (`0x0002`) set (`0007 -> 0003` on `e1000e`/`igb`, `0006 -> 0002` on `xhci`). PCIe FLR (`a8.w=8000` on `igb`) is blocked as a read-only field under `permissive=0`. On QEMU's emulated `e1000e`/`igb`, `PMCSR D3hot -> D0` left `PCI_COMMAND=0007` even though both advertise `NoSoftRst-` (real PCIe hardware with `NoSoftRst-` resets `PCI_COMMAND` to 0 on `D3hot -> D0`, not tested on physical hardware here).
   - Under `permissive=1` (e.g. `qvm-pci ... -o permissive=True`), writing PCIe FLR (`a8.w=8000`) on `00:06.0` (`igb`, `FLReset+`) from the PV64 `pcifront` domain immediately cleared hardware `PCI_COMMAND` from `0x0007` to `0x0000` (`PCI_COMMAND_MEMORY = 0`).
   - Also checked `qemu-xen-4.22.0` (`hw/xen/xen_pt_config_init.c:623`): `PCI_COMMAND` has `emu_mask = 0x0743`, so stock QEMU emulates `PCI_COMMAND_MEMORY` writes from an HVM guest rather than forwarding them to hardware.

2. Core hypervisor defect (`msi_set_mask_bit()` `msi.c:363` and `__pci_disable_msix()` `msi.c:1142`, 3/3 runs in `logs/x04-release-run{1,2,3}.log`):
   - With `00:05.0` (`nec-usb-xhci`) passed through to HVM guest `hvm04` (`xhci_hcd` bound, MSI-X vector 0 unmasked: `MMIO[0xfeb9700c] = 0x00000000`), setting `PCI_MSIX_FLAGS_MASKALL` (`92.w=c00f`), clearing `PCI_COMMAND_MEMORY` (`04.w=0004`), and calling `xc_physdev_unmap_pirq` (which executes both `shutdown_msi_irq()` -> `msi_set_mask_bit()` at `msi.c:363` and `__pci_disable_msix()` at `msi.c:1142`) produced 0 warnings (`WARNINGS_COUNT=0`).
   - Re-enabling `PCI_COMMAND_MEMORY` (`04.w=0006`) and clearing `MASKALL` (`92.w=800f`) read back `MSIX=800f` (`MASKALL` clear, proving `host_maskall` remained 0) and `MMIO[0xfeb9700c] = 0x00000000` (freed entry 0 still unmasked in hardware).
   - Hotplugging a `usb-tablet` into `ptxhci` via QMP immediately fired the freed vector and triggered a live VT-d interrupt-remapping fault in `xl dmesg` (`reason 22 - Present field in the IRTE entry is clear`) in 3/3 runs.

### Where it ran, versions, and KSM state

- Host: `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, `ksm/run=0`), nested VMs `x04-pb`, `x04-norm`, `x04-rel1`, `x04-rel2`, `x04-rel3` (`xen44` release, `mem-merge=off`).
- Unmodified stock `xen44` release hypervisor: `xen_version: 4.22.0`, `debug=n`, `cc_compiler: gcc (Debian 14.2.0-19) 14.2.0`, `build_id: 1732212c769a56f201d9028c8c9b09debda9d5bd`, `virt_caps: pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`.
- Dom0 kernel: `6.12.122+deb13-amd64` (`xen-pciback` module).
- Dom0 `boot_id`s (all `ksm/run=0`):
  - `x04-pciback-reach`: `9db8defa-97ac-42e1-9dcb-6d29c72b6c65`
  - `x04-release-normal`: `8c652f1d-3056-4dfa-a111-7905e854bab9`
  - `x04-release-run1`: `e0c46942-537c-4a84-8898-7bfef0fcc6c9`
  - `x04-release-run2`: `57765e94-0478-4bec-9e0c-9c5c19a56aa5`
  - `x04-release-run3`: `cde0808e-cf49-4aae-a1ed-f559dee5b8bf`
- Raw logs: `logs/x04-pciback-reach.log`, `logs/x04-release-normal.log`, `logs/x04-release-run{1,2,3}.log` and matching `-serial.log`/`.info` files.

### Commands (to reproduce and to test a fix)

```bash
# On aws (with R=/srv/qubes-lab/runs/completion-20261212/XL-055):
mkdir -p /tmp/xl055-vm
cp $R/scripts/{boot.sh,stop.sh,qmp_cmd.py,mmio32.c,x04_ctl.py,run_x04.sh,run_x04_pciback.sh} /tmp/xl055-vm/

# 1. xen-pciback reachability check:
/tmp/xl055-vm/run_x04_pciback.sh x04-pb 22553

# 2. Normal-use + XSA-237 baseline check (decoding ON, and decoding OFF with MASKALL=0):
/tmp/xl055-vm/run_x04.sh x04-norm release 22553 x04-release-normal 1

# 3. Defect reproduction (repeat 3x; post-fix, Step 4 should log the masking warning,
#    Step 5 should read back MSIX=c00f with MASKALL forced on by host_maskall, and
#    Step 6 QMP hotplug should produce zero VT-d INTR-REMAP faults):
/tmp/xl055-vm/run_x04.sh x04-rel1 release 22554 x04-release-run1 0
```

### Decisive lines (verbatim)

From `logs/x04-pciback-reach.log`:

```text
[after CMD=0000 (permissive=0)] HW: 04(CMD=0003 MSIX=0004) 05(CMD=0002 MSIX=000f) 06(CMD=0003 PM=0000 MSIX=0009)
[after MASKALL=1 (permissive=0, allow_interrupt_control=1)] HW: 04(CMD=0007 MSIX=4004) 05(CMD=0006 MSIX=400f) 06(CMD=0007 PM=0000 MSIX=4009)
[after MASKALL=0 (permissive=0, allow_interrupt_control=1)] HW: 04(CMD=0007 MSIX=0004) 05(CMD=0006 MSIX=000f) 06(CMD=0007 PM=0000 MSIX=0009)
[after PMCSR=D3hot (permissive=0)] HW: 04(CMD=0007 MSIX=0004) 05(CMD=0006 MSIX=000f) 06(CMD=0007 PM=0003 MSIX=0009)
[after PMCSR=D0 (permissive=0)] HW: 04(CMD=0007 MSIX=0004) 05(CMD=0006 MSIX=000f) 06(CMD=0007 PM=0000 MSIX=0009)
[after FLR a8=8000 (permissive=0)] HW: 04(CMD=0007 MSIX=0004) 05(CMD=0006 MSIX=000f) 06(CMD=0007 PM=0000 MSIX=0009)
>>> dom0 enabled permissive=1 on 0000:00:06.0
[after FLR a8=8000 (permissive=1)] HW: 04(CMD=0007 MSIX=0004) 05(CMD=0006 MSIX=000f) 06(CMD=0000 PM=0000 MSIX=0009)
```

From `logs/x04-release-run1.log` (identical behavior in `run2` and `run3`):

```text
Step 1 initial: CMD=0406 MSIX=800f MMIO[0xfeb9700c] = 0x00000000
Step 2: Set PCI_MSIX_FLAGS_MASKALL (0x4000 -> 0xc00f) so guest_maskall=1, host_maskall=0
After setting MASKALL: MSIX=c00f
Step 3: Clear PCI_COMMAND_MEMORY (0x0004, memory_decoded=false)
After clearing MEM decode: CMD=0004
Step 4: Unmap pirq=55 (exercises BOTH msi_set_mask_bit msi.c:363 via shutdown_msi_irq AND __pci_disable_msix msi.c:1142)
xc_physdev_unmap_pirq(d1, pirq=55) rc=0 errno=0
--- xl dmesg warnings after unmap (expect NONE!) ---
WARNINGS_COUNT=0
Step 5: Re-enable PCI_COMMAND_MEMORY (0x0006) and clear MASKALL (write 0x800f)
After clearing MASKALL: CMD=0006 MSIX=800f MMIO[0xfeb9700c] = 0x00000000
Step 6: Trigger real hardware interrupt on freed MSI-X vector 0 via QMP device_add usb-tablet...
(XEN) [   16.547423] [VT-D]INTR-REMAP: Request device [0000:00:05.0] fault index 31
(XEN) [   16.548562] [VT-D]INTR-REMAP: reason 22 - Present field in the IRTE entry is clear
```

### Normal-use check

From `logs/x04-release-normal.log` (on unmodified stock `xen44` release):

1. Normal xHCI MSI-X interrupt delivery and decode-ON unmap: hotplugging `usb-tablet` delivered 30 interrupts to `hvm04` (`60: 0 0 -> 7 0 -> 30 0 PCI-MSIX-0000:00:04.0 0-edge xhci_hcd`). Unmapping `pirq=55` with decoding ON masked vector 0 cleanly (`MMIO[0xfeb9700c]: 0x00000000 -> 0x00000001`).
2. XSA-237 baseline (decoding OFF with `MASKALL=0` before unmap): unmapping `pirq=55` logged `(XEN) [   29.950784] cannot mask IRQ 50: masking MSI-X on Dom2's 0000:00:05.0` and set `host_maskall=1`, so writing `0x800f` after re-enabling decode read back `MSIX=c00f` (`MASKALL` forced on).

### Evidence tier

Live pre-fix reproduction on unmodified stock `xen44` release hypervisor with emulated Intel VT-d interrupt remapping (3/3 defect runs + normal-use + XSA-237 baseline + `xen-pciback` reachability run). Clearing `PCI_COMMAND_MEMORY` in the defect runs used dom0 `setpci` on `00:05.0` (`FLReset-`); the separate `xen-pciback` test confirmed a PV64 `pcifront` domain can clear `PCI_COMMAND_MEMORY` via FLR under `permissive=1` on `00:06.0`, cannot clear it via `PCI_COMMAND=0000` or FLR under `permissive=0`, and can write `PMCSR D3hot -> D0` under `permissive=0` (whose hardware reset effect on `NoSoftRst-` physical PCIe devices was not tested on bare metal).

---

## X44-0147R-06 (`xen/arch/x86/msi.c:1085` - `__pci_enable_msix` leaves MSI on `pdev->msi_list`, corrupting/crashing `pci_restore_msi_state`)

LAB X44-0147R-06: reproduced

### Summary

Confirmed every prediction in `R/XV-R01/VERIFY.md` on unmodified stock `xen44` debug (3/3 runs) and unmodified stock `xen44` release (3/3 runs), driven by an ordinary HVM guest through stock `qemu-xen-4.22.0` (settling `VERIFY.md`'s question on QEMU: stock `xen_pt_msgctrl_reg_write()` and `xen_pt_msixctrl_reg_write()` do not check each other, so an HVM guest writing MSI enable then MSI-X enable builds the mixed `pdev->msi_list` directly):

- Enabling MSI then MSI-X on `00:04.0` (`e1000e`) from HVM guest `hvm06` logs `MSI already in use on 0000:00:04.0` and leaves both an `MSI` descriptor and an `MSI-X` descriptor on `0000:00:04.0`'s `pdev->msi_list` (`MSIs < 35 36 >` in `xl debug-key Q` / `M`).
- On unmodified `xen44` debug (`debug=y`, 3/3 runs), `PHYSDEVOP_restore_msi(00:04.0)` immediately panics at `Assertion '!type || type == entry->msi_attrib.type' failed at /usr/src/xen-4.22.0/xen/arch/x86/msi.c:1373`.
- On unmodified `xen44` release (`debug=n`, 3/3 runs):
  - Subcase A (decoding ON, `MASKALL` set first: `MSI=0080 MSIX=c004`): `PHYSDEVOP_restore_msi(00:04.0)` returns `rc=0`, overwrites MSI-X control with the stale MSI control value `| PCI_MSIX_FLAGS_ENABLE`, clears `MASKALL`, and leaves BOTH MSI and MSI-X enabled simultaneously (`MSI=0081 MSIX=8004`).
  - Subcase B (decoding OFF, `CMD=0004`, unmasked MSI-X entry): `PHYSDEVOP_restore_msi(00:04.0)` skips the `else if (!type && ...)` `memory_decoded()` check and immediately crashes the release hypervisor at `Xen BUG at /usr/src/xen-4.22.0/xen/arch/x86/msi.c:1404`.

### Where it ran, versions, and KSM state

- Host: `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, `ksm/run=0`), nested VMs `probe-debug`, `x06-dbg2`, `x06-dbg3` (`xen44` debug) and `x06-rel1`, `x06-rel2`, `x06-rel3` (`xen44` release), all `mem-merge=off`.
- Unmodified stock `xen44` debug: `xen_version: 4.22.0`, `debug=y`, `build_id: 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`. Dom0 `boot_id`s (all `ksm/run=0`): `730b1514-0f9a-434c-b849-e7317e995fba` (run 1), `6f712a7c-670e-4897-aa82-aba462fa541d` (run 2), `b2d42657-2bcf-44f3-bd94-143b8984e097` (run 3).
- Unmodified stock `xen44` release: `xen_version: 4.22.0`, `debug=n`, `build_id: 1732212c769a56f201d9028c8c9b09debda9d5bd`. Dom0 `boot_id`s (all `ksm/run=0`): `7ed35845-db36-4e77-ac7f-329f286329cf` (run 1 + normal check), `b2c85ea0-a55b-45ac-b425-45ea1df55e21` (run 2), `b54c00dc-40ad-490f-9bb3-066724c9c37c` (run 3).
- Raw logs: `logs/x06-debug-run1-serial.log`, `logs/x06-debug-run{2,3}.log`, `logs/x06-release-run{1,2,3}.log` and matching `-serial.log`/`.info` files.

### Commands (to reproduce and to test a fix)

```bash
# On aws (with R=/srv/qubes-lab/runs/completion-20261212/XL-055):
mkdir -p /tmp/xl055-vm
cp $R/scripts/{boot.sh,stop.sh,restore_msi.c,hvm_msi_mix.c,run_x06.sh} /tmp/xl055-vm/

# Debug build (hits ASSERT at msi.c:1373):
/tmp/xl055-vm/run_x06.sh x06-dbg debug 22551 x06-debug-run 1

# Release build (normal-use check, Subcase A MSI=0081 MSIX=8004, Subcase B BUG at msi.c:1404):
/tmp/xl055-vm/run_x06.sh x06-rel release 22552 x06-release-run 1

# Expected post-fix result (e.g. __pci_enable_msix returning -EBUSY while MSI entries exist):
#   hvm_msi_mix fails to create a mixed list, xl debug-key Q lists only the single MSI entry,
#   and PHYSDEVOP_restore_msi returns cleanly with no ASSERT, no BUG, and no dual MSI+MSI-X enable.
```

### Decisive lines (verbatim)

From `logs/x06-debug-run1-serial.log` (identical in `x06-debug-run2` and `x06-debug-run3`):

```text
(XEN) [  573.602538] MSI already in use on 0000:00:04.0
(XEN) [  574.165052]  MSI     35 vec=5f  fixed  edge   assert phys    cpu dest=00000002 mask=0/  /?
(XEN) [  574.166421]  MSI-X   36 vec=6f  fixed  edge   assert phys    cpu dest=00000003 mask=1/  /0
(XEN) [  574.188409] 0000:00:04.0 - d9 - node -1  - MSIs < 35 36 >
(XEN) [  575.227405] Assertion '!type || type == entry->msi_attrib.type' failed at /usr/src/xen-4.22.0/xen/arch/x86/msi.c:1373
(XEN) [  575.271827]    [<ffff82d040314804>] R pci_restore_msi_state+0x24e/0x3c1
(XEN) [  575.272909]    [<ffff82d04032c7b8>] F do_physdev_op+0x120f/0x14ad
(XEN) [  575.277261] Panic on CPU 0:
(XEN) [  575.277764] Assertion '!type || type == entry->msi_attrib.type' failed at /usr/src/xen-4.22.0/xen/arch/x86/msi.c:1373
```

From `logs/x06-release-run1.log` and `logs/x06-release-run1-serial.log` (identical in `x06-release-run2` and `x06-release-run3`):

```text
(XEN) [   17.230648] MSI already in use on 0000:00:04.0
(XEN) [   18.196592] 0000:00:04.0 - d2 - node -1  - MSIs < 35 36 >
RELEASE SUBCASE A (decode ON, MASKALL set first): before restore MSI=0080 MSIX=c004
PHYSDEVOP_restore_msi(00:04.0) rc=0 errno=0 (Success)
RELEASE SUBCASE A after restore: MSI=0081 MSIX=8004
RELEASE SUBCASE B (decode OFF): CMD=0004 -> calling restore_msi (expect BUG at msi.c:1404)...
(XEN) [   19.265804] Xen BUG at /usr/src/xen-4.22.0/xen/arch/x86/msi.c:1404
(XEN) [   19.305757]    [<ffff82d04030c52a>] R pci_restore_msi_state+0x1aa/0x3eb
(XEN) [   19.306832]    [<ffff82d040321f3e>] S do_physdev_op+0x4fe/0x12eb
```

### Normal-use check

On both unmodified `xen44` debug (`probe-debug`) and unmodified `xen44` release (`logs/x06-release-run1.log`), booting `hvm06` with `00:04.0` in `msix_only` mode (`0000:00:04.0 - d1 - node -1 - MSIs < 35 >`) and calling `PHYSDEVOP_restore_msi(00:04.0)` succeeded cleanly with decoding ON (`rc=0`, `MSI=0080 MSIX=8004`) and returned `-ENXIO` (`rc=-1 errno=6`) without crashing when decoding was OFF (`CMD=0004`).

### Evidence tier

Live pre-fix reproduction on unmodified stock `xen44` debug (3/3) and unmodified stock `xen44` release (3/3) hypervisors with emulated Intel VT-d, driven by an HVM guest through stock `qemu-xen-4.22.0` plus dom0 `PHYSDEVOP_restore_msi` (with dom0 `setpci` clearing `PCI_COMMAND_MEMORY` in Subcase B).
