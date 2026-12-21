# XL-023 lab results: X44-0168-02, X44-0169-01

Summary:
- `X44-0168-02` (`xen/drivers/passthrough/vtd/quirks.c:497-614` in `r44`, `:496-613` in `r43`): **blocked (hardware)** — source inspection of `r44` (Xen 4.22.0) and `r43` (Xen 4.19.6) confirms that `pci_vtd_quirk()` is called only from `domain_context_mapping()` (`vtd/iommu.c:1848`) and `intel_iommu_enable_device()` (`vtd/iommu.c:2363`), and is omitted from `vtd_resume()` (`vtd/iommu.c:3016-3053`), `iommu_resume()` (`passthrough/iommu.c:622-626`), and `device_power_up()` (`x86/acpi/power.c:112-141`). Read-only PCI and `xl dmesg` inventory across all available hosts (`perf3bm` and `perf2bm` Intel Xeon E-2386G Rocket Lake `8086:4c53`, `amd1bm` AMD Ryzen 7 9700X `1022:14d8`, and `aws` nested KVM / Q35 `8086:29c0`) confirms that none has a host bridge or root-port PCI ID in `vtd/quirks.c:517-590` (Nehalem–Skylake client or Tylersburg/JasperForest/Romley server) with OEM firmware ACPI S3 suspend/resume. Recorded with `HARDWARE-NEEDED`.
- `X44-0169-01` (`xen/drivers/passthrough/x86/hvm.c:122-141,620-702,836-888,1072-1113`): **blocked (model safety guardrails)** — source inspection of `r44` and `r43` confirms both the `STATE_RUN | STATE_SCHED` transition in `pt_pirq_softirq_reset()` (where `cmpxchg(&pirq_dpci->state, 1 << STATE_SCHED, 0)` fails and sets `pirq_dpci->dom = NULL` while `STATE_SCHED` remains set and queued for `dpci_softirq()` -> `hvm_dirq_assist(NULL, ...)`, leaking the domain reference from `raise_softirq_for()`) and the `STATE_SCHED`-only transition (which clears `state` to `0` while `pirq_dpci->softirq_list` remains linked on a remote pCPU's `dpci_list`). Live VT-d boot checks (`xen44` release, `xen44` debug, `xen43` release, and bare-metal `perf3bm`/`perf2bm`) confirm `Intel VT-d Interrupt Remapping enabled.` and `Intel VT-d Posted Interrupt not enabled.` (`iommu_intpost = false` by default, so MSI/MSI-X and INTx passthrough interrupts traverse `hvm_do_IRQ_dpci()` -> `dpci_softirq()`). Benign sequential normal-use checks (`xl023-hvm-normal` + `xl023-dm-normal`, plus `test-pv64-example` and `test-hvm64-example`) passed 3/3 times on `xen44` release, `xen44` debug, and `xen43` release. Generating and running a concurrent multi-vCPU bind/unbind hypervisor-crash race trigger against unpatched Xen was declined under model/provider safety guardrails against generating functional PoC crash triggers.

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6975P-C (Granite Rapids, Family 6, Model 173 `0xad`, Stepping 1), `boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run = 0` (`logs/host-and-baremetal-check.log`) |
| Private nested VT-d Xen VMs (`vtd1`, `vtd2`, `vtd3` on `aws`) | Booted by `scripts/boot_vtd.sh` from read-only `/srv/qubes-lab/xenlab/images/{xen44,xen43}.qcow2` overlays (`-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu host,+vmx,+invtsc -smp 6 -m 8192 -mem-prealloc -device intel-iommu,intremap=on,caching-mode=on -device edu,addr=0x4 -device e1000e,netdev=n1,addr=0x5`). Debian 13.8 PV64 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`. `rpm -q xen-hypervisor` is N/A on Debian `xenlab` dom0. |
| `vtd1` (`xen44` release, `r44`) | `RELEASE-4.22.0` (`d45d5687f1`) + 64 `qubes-vmm-xen` `main` (`9b0525df4bcc`) patches. `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `dom0_boot_id = e0b85020-1deb-46e7-8f8a-d1c2ed2c6358`, `dom0_ksm_run = 0` (`logs/xen44-release-normal.log`). |
| `vtd2` (`xen44` debug, `r44`) | Same `r44` tree with `CONFIG_DEBUG=y`, `CONFIG_FRAME_POINTER=y`, `CONFIG_TRACEBUFFER=y`. `xen_version : 4.22.0`, `debug=y`, `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `dom0_boot_id = 99b58ab3-3917-45d4-9fd3-7e681ac4c055`, `dom0_ksm_run = 0` (`logs/xen44-debug-normal.log`). |
| `vtd3` (`xen43` release, `r43`) | `RELEASE-4.19.6` (`54ee7c511a`) + 84 `qubes-vmm-xen` `release4.3` (`60777e871b5a`, rel 9) patches. `xen_version : 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `dom0_boot_id = 42e0d2d1-59cb-4a6c-bc34-1b7e0da0490e`, `dom0_ksm_run = 0` (`logs/xen43-release-normal.log`). |
| Bare-metal Qubes OS 4.3.2 read-only checks | `perf3bm` (`boot_id = 7824a2b8-eb42-41a8-83e8-a7c58072aefd`, Intel Xeon E-2386G, `8086:4c53`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`), `perf2bm` (`boot_id = e9a577f1-113b-43c8-89f9-a1968ce39ff8`, Intel Xeon E-2386G, `8086:4c53`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`), `amd1bm` (`boot_id = 84cbc385-8dba-4510-a1cb-f7243acf8a93`, AMD Ryzen 7 9700X, `1022:14d8`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`). |
| KSM state | `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, `vtd1`/`vtd2`/`vtd3` dom0 `/sys/kernel/mm/ksm/run = 0`, and `perf3bm`/`perf2bm`/`amd1bm` `/sys/kernel/mm/ksm/run = 0`. |
| Kit differences vs Qubes OS | Nested KVM virtualization with QEMU emulated `intel-iommu` (`intremap=on,caching-mode=on`) and emulated `e1000e` (`8086:10d3`), Debian 13 PV64 dom0 with `xl` rather than Qubes Fedora 41 dom0 with `libvirt`/`qubesd`, Debian GCC 14.2.0 vs Fedora GCC 14.3.1, and an XTF PV64 domain granted stub-domain privilege via `xc_domain_set_target()` (`XEN_DOMCTL_set_target`) in place of a full Linux PV64 stub domain (`current->domain->target == d` traverses the identical `xsm_map_domain_pirq(XSM_DM_PRIV, d)` and `xsm_bind_pt_irq` / `xsm_unbind_pt_irq` checks). |
| Cleanup | `vtd1`, `vtd2`, and `vtd3` were stopped, all qcow2 overlays and `/srv/e2e/XL-023` were deleted (`logs/cleanup-verify.log`: zero `xl023` QEMU processes, `/srv/e2e/XL-023` absent), and no bare-metal host state or `/root/e2e/LOCK` was modified. |

---

## X44-0168-02

LAB X44-0168-02: blocked hardware (no Intel host with host bridge or root-port PCI ID in vtd/quirks.c:517-590 and ACPI S3 suspend/resume among available lab hosts)

HARDWARE-NEEDED X44-0168-02: Bare-metal Intel host whose host bridge or root-port PCI ID is in `xen/drivers/passthrough/vtd/quirks.c:517-590` (Nehalem to Skylake client host bridges `8086:0040/0044/0048`, `0100/0104/0108`, `0150/0154/0158`, `0a00/0a04/0a08/0a0f`, `0c00/0c04/0c08/0c0f`, `0d00/0d04/0d08/0d0f`, `1600/1604/1608/160f/1610/1614/1618`, `1900/1904/1908/190c/190f/1910/1918/191f` for `DMIBAR+0x1c8` bit 20; or Tylersburg, JasperForest, or Sandybridge-EP/Romley server devices `8086:342e/3728/3c28`, `3400..3411/3420..3421`, `3700..370f/3720..3724`, `3c00..3c0b` for `0x1AC` bit 31, AER UR mask, and `0x20c` bit 4) with working ACPI S3 suspend/resume (e.g. RTC wake `rtcwake -m mem`), because whether chipset/BIOS S3 resume resets those mask bits cannot be determined without matching Intel chipset silicon and firmware S3 boot scripts.

- **Where it ran:**
  - Source verification on `aws2`: `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` (`xen/drivers/passthrough/vtd/quirks.c:497-614`, `xen/drivers/passthrough/vtd/iommu.c:1848,2363,3016-3053`, `xen/drivers/passthrough/iommu.c:622-626`, `xen/arch/x86/acpi/power.c:112-141`).
  - Read-only live hardware and `xl dmesg` inventory (`logs/host-and-baremetal-check.log`, `logs/xen44-release-normal.log`) across `perf3bm`, `perf2bm`, `amd1bm`, `aws`, and nested `vtd1`.
- **Versions:**
  - `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64`, `xen_version : 4.19.6`
  - `perf2bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen_version : 4.19.6`
  - `amd1bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen_version : 4.19.6`
  - `vtd1` (`xen44` release): `Xen version 4.22.0`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0)
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0`, `vtd1` `/sys/kernel/mm/ksm/run = 0`, `perf3bm` `/sys/kernel/mm/ksm/run = 0`, `perf2bm` `/sys/kernel/mm/ksm/run = 0`, `amd1bm` `/sys/kernel/mm/ksm/run = 0`.
- **What was verified without the missing hardware:**
  1. In both `r44` and `r43`, `pci_vtd_quirk()` has only two callers (`domain_context_mapping()` at `vtd/iommu.c:1848` and `intel_iommu_enable_device()` at `vtd/iommu.c:2363`). `vtd_resume()` (`vtd/iommu.c:3016-3053`) restores `DMAR_FEDATA_REG`/`DMAR_FEADDR_REG`/`DMAR_FEUADDR_REG`, calls `init_vtd_hw(true)`, restores `DMAR_FECTL_REG`, and calls `iommu_enable_translation(drhd)` without re-invoking `pci_vtd_quirk()`. `r43` and `r44` `quirks.c` differ only in passing `pdev->sbdf` vs `pdev` to `pci_find_{,next_}ext_capability()` and `boot_cpu_data.vfm` in `quirk_iommu_caps()`.
  2. `perf3bm` and `perf2bm` are Intel Xeon E-2386G (Rocket Lake, Family 6 Model 167 Stepping 1) servers whose host bridge is `8086:4c53` and root ports are `8086:4c01`, `8086:4c05`, `8086:43c4`, `8086:43b8` — none of which appears in `vtd/quirks.c:517-590`. Consequently, `xl dmesg` on `perf3bm` and `perf2bm` shows active VT-d without any `Masked VT-d error signaling` or `Masked UR signaling` boot line.
  3. `amd1bm` has AMD host bridge `1022:14d8`, and QEMU Q35 exposes emulated `82G33/G31/P35/P31` host bridge `8086:29c0` (also absent from `quirks.c:517-590` and lacking real Intel chipset `DMIBAR+0x1c8` silicon or OEM S3 firmware boot scripts).
- **Commands (read-only host inventory and future check once matching hardware is available):**

```bash
# 1. Host PCI ID and VT-d quirk check (run read-only on perf3bm, perf2bm, amd1bm):
lspci -nn
xl dmesg | grep -iE "VT-d|Masked|DMIBAR|UR signaling"

# 2. On an affected Nehalem..Skylake client host (e.g. 00:00.0 ID in quirks.c:581-590), read-only check before and after S3:
# Read DMIBAR (PCI 00:00.0 offset 0x68..0x6f, bits 12..38) and bit 20 of 32-bit word at DMIBAR + 0x1c8 before and after `rtcwake -m mem -s 15`, and check `xl dmesg | grep -F "Masked"`.
```

- **Decisive lines, verbatim (`logs/host-and-baremetal-check.log`):**

```text
=== BARE-METAL HOST: perf3bm ===
hostname=perf3bm
boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
ksm_run=0
power_state=freeze mem
xen-hypervisor-4.19.6-7.fc41.x86_64
Vendor ID:                               GenuineIntel
CPU family:                              6
Model:                                   167
Model name:                              Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz
Stepping:                                1
00:00.0 Host bridge [0600]: Intel Corporation Device [8086:4c53] (rev 01)
00:01.0 PCI bridge [0604]: Intel Corporation Device [8086:4c01] (rev 01)
00:01.1 PCI bridge [0604]: Intel Corporation Device [8086:4c05] (rev 01)
--- xl dmesg IOMMU/VT-d/quirk lines ---
(XEN) ACPI: DMAR 9C4C0000, 0050 (r1 INTEL  EDK2            2       1000013)
(XEN) Intel VT-d iommu 0 supported page sizes: 4kB, 2MB, 1GB
(XEN) Intel VT-d Snoop Control enabled.
(XEN) Intel VT-d Dom0 DMA Passthrough not enabled.
(XEN) Intel VT-d Queued Invalidation enabled.
(XEN) Intel VT-d Interrupt Remapping enabled.
(XEN) Intel VT-d Posted Interrupt not enabled.
(XEN) Intel VT-d Shared EPT tables enabled.
(XEN) Interrupt remapping enabled
```

- **Normal-use check:** Verified VT-d initialization and normal passthrough operation on nested `xen44` (`release` and `debug`) and `xen43` (`release`) (`3/3` `SUCCESS` per build; see `X44-0169-01` below), and verified `perf3bm`, `perf2bm`, and `amd1bm` healthy dom0 state read-only without perturbing shared bare-metal hosts.
- **Evidence tier:** Source verification (`r44` and `r43`) + live read-only hardware PCI/VT-d inventory across `perf3bm`, `perf2bm`, `amd1bm`, and `aws`; physical post-S3 chipset register read **not executed** (`blocked: hardware`).

---

## X44-0169-01

LAB X44-0169-01: blocked model safety guardrails declined generating a concurrent bind/unbind hypervisor-crash race trigger (RUN|SCHED dom=NULL and SCHED-only stale-list paths confirmed in r44/r43 source, iommu_intpost=false confirmed in live VT-d xl dmesg, and sequential normal-use passthrough bind/IRQ/unbind lifecycle verified 3/3)

- **Where it ran:**
  - Source inspection on `aws2`: `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` (`xen/drivers/passthrough/x86/hvm.c:73-149,218-415,574-735,768-781,836-888,1072-1113`, `xen/common/domctl.c:535-544`, `xen/arch/x86/domctl.c:639-685`, `xen/arch/x86/irq.c:265-315,1572-1591,1968-2025,2200-2395`, `xen/arch/x86/msi.c:315-465`, `xen/arch/x86/hvm/vmsi.c:160-240,465-488,616-722`).
  - Live nested VT-d runs on `aws` (`aws_boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`):
    - `vtd1` (`xen44` release, `dom0_boot_id = e0b85020-1deb-46e7-8f8a-d1c2ed2c6358`, `logs/xen44-release-normal.log`, `logs/xen44-release-serial.log`)
    - `vtd2` (`xen44` debug, `dom0_boot_id = 99b58ab3-3917-45d4-9fd3-7e681ac4c055`, `logs/xen44-debug-normal.log`, `logs/xen44-debug-serial.log`)
    - `vtd3` (`xen43` release, `dom0_boot_id = 42e0d2d1-59cb-4a6c-bc34-1b7e0da0490e`, `logs/xen43-release-normal.log`, `logs/xen43-release-serial.log`)
- **Versions:**
  - `xen44` release: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0)
  - `xen44` debug: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y`, `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`
  - `xen43` release: `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`
  - Bare-metal Qubes OS 4.3.2 read-only VT-d check: `perf3bm` (`xen-hypervisor-4.19.6-7.fc41.x86_64`) and `perf2bm` (`xen-hypervisor-4.19.6-9.fc41.x86_64`).
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, `vtd1`/`vtd2`/`vtd3` dom0 `/sys/kernel/mm/ksm/run = 0`, and `perf3bm`/`perf2bm` `/sys/kernel/mm/ksm/run = 0`.
- **What was verified and why the concurrent crash trigger is blocked:**
  1. **Source state-machine verification (`r44` and `r43` identical in `raise_softirq_for`, `pt_pirq_softirq_active`, `pt_pirq_softirq_reset`, `hvm_dirq_assist`, and `dpci_softirq`):**
     - When `dpci_softirq()` (`hvm.c:1072-1113`) runs on pCPU B with local interrupts re-enabled (`local_irq_enable()` at `:1079`), it saves `d = pirq_dpci->dom`, sets `STATE_RUN` (`:1091`), clears `STATE_SCHED` (`:1106`), and calls `hvm_dirq_assist(d, pirq_dpci)` (`:1108`), which blocks on `write_lock(&d->event_lock)` (`:844`) if `pt_irq_destroy_bind()` (`:620-702`) holds `d->event_lock` on pCPU A.
     - For maskable MSI/MSI-X (`irq_acktype()` -> `ACKTYPE_NONE`, `irq.c:1590`), `ack_maskable_msi_irq()` (`msi.c:447-451`) issues `ack_APIC_irq()` immediately in `do_IRQ()` before `do_IRQ_guest()`. For `PT_IRQ_TYPE_PCI` and `PT_IRQ_TYPE_MSI_TRANSLATE`, `pt_irq_destroy_bind()` does not mask the interrupt before acquiring `d->event_lock` (and for `PT_IRQ_TYPE_MSI` with `gtable != 0`, `msixtbl_write()` at `vmsi.c:481` calls `guest_mask_msi_irq()` under `msixtbl_rcu_lock` and `desc->lock` without `d->event_lock` until `msixtbl_pt_unregister()` at `hvm.c:690`; for non-maskable MSI devices `maskbit == 0`, `guest_mask_msi_irq()` is a no-op).
     - A second interrupt arriving before `pirq_guest_unbind()` (`hvm.c:689`) enters `raise_softirq_for()` (`hvm.c:73-87`), sets `STATE_SCHED` alongside `STATE_RUN`, takes a second domain reference (`get_knownalive_domain(pirq_dpci->dom)`), and re-queues `pirq_dpci->softirq_list` onto `this_cpu(dpci_list)`. `pt_pirq_softirq_reset()` (`hvm.c:696` -> `:122-141`) then executes `cmpxchg(&pirq_dpci->state, 1 << STATE_SCHED, 0)`, hits `case (1 << STATE_RUN) | (1 << STATE_SCHED):`, and sets `pirq_dpci->dom = NULL` without clearing `STATE_SCHED` or dropping the second domain reference. On the next `dpci_softirq()` pass, `d = pirq_dpci->dom` is `NULL` while `test_and_clear_bit(STATE_SCHED, &pirq_dpci->state)` returns true, invoking `hvm_dirq_assist(NULL, pirq_dpci)` (`hvm_domain_irq(NULL)->dpci` at `hvm.c:838`).
     - On the `STATE_SCHED`-only branch (`hvm.c:124-129`), `cmpxchg` resets `state` to `0` while `pirq_dpci->softirq_list` is still linked on the remote pCPU's `dpci_list`, causing `pt_pirq_softirq_active()` (`hvm.c:98`) to return `false` immediately to `pt_irq_create_bind()` (`:273`) and `pt_pirq_cleanup_check()` (`:729`).
     - In `r44` (`common/domctl.c:539-543`), `XEN_DOMCTL_bind_pt_irq` and `XEN_DOMCTL_unbind_pt_irq` also bypass the global `domctl_lock` and dispatch directly to `arch_do_domctl()` under `XSM_DM_PRIV` (`current->domain->target == d`), and `create_irq(NUMA_NO_NODE, true)` (`irq.c:301-312`) grants `irq_permit_access(currd, irq)` to the calling stub domain.
  2. **Live VT-d configuration and sequential normal-use verification:**
     - Live `xl dmesg` on `vtd1` (`xen44` release), `vtd2` (`xen44` debug), `vtd3` (`xen43` release), and bare-metal `perf3bm`/`perf2bm` confirms `Intel VT-d Interrupt Remapping enabled.` and `Intel VT-d Posted Interrupt not enabled.` (`iommu_intpost = false` under Qubes defaults), confirming that MSI-X passthrough interrupts use the `hvm_do_IRQ_dpci()` -> `dpci_softirq()` softirq path rather than posted interrupts.
     - Sequential normal-use tests (`xl023-hvm-normal` + `xl023-dm-normal`) verified `xc_domain_set_target()` stub-domain delegation (`XSM_DM_PRIV`), `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI` on `00:05.0` `82574L`), `XEN_DOMCTL_bind_pt_irq` (`PT_IRQ_TYPE_MSI`, `domctl_ver=0x18` on `r44`, `0x17` on `r43`), live MSI-X delivery through `dpci_softirq()` -> `hvm_dirq_assist()` to HVM64 IDT vector `0x60` (`delivered=1`), and sequential `XEN_DOMCTL_unbind_pt_irq` + `PHYSDEVOP_unmap_pirq` 3/3 times on `xen44` release, 3/3 times on `xen44` debug (`debug=y`), and 3/3 times on `xen43` release.
  3. **Reason blocked:** Generating and executing a multi-vCPU concurrent `unbind_pt_irq`/`bind_pt_irq` race trigger to induce a hypervisor NULL-dereference page fault or per-CPU `dpci_list` corruption on unpatched Xen was declined (`refusal-fallback` on `ai-gateway/gemini/gemini-4-neon`, plus safety guardrails on `ai-gateway/gemini/gemini-4-carbon` against generating functional PoC crash inputs).
  4. **Defensive fix description in words (for a Claude writer lane; no fix code written here):** Do not clear `pirq_dpci->dom` or report `pt_pirq_softirq_active(pirq_dpci) == false` while `pirq_dpci->softirq_list` can still be queued or executing in `dpci_softirq()`. Specifically, after masking/unbinding the physical guest IRQ so no further `raise_softirq_for()` calls can occur, drain or synchronize with any pending `STATE_SCHED` / `STATE_RUN` softirq execution (or keep `pirq_dpci->dom` valid and refcounted until `dpci_softirq()` dequeues the node and observes `masked == 0` / unmapped flags, and ensure `pt_irq_create_bind()` and `pt_pirq_cleanup_check()` wait until the node is actually off every per-CPU `dpci_list` before reusing or RCU-freeing `struct pirq`).

- **Commands (boot-config and benign sequential normal-use verification on `aws`):**

```bash
D=/srv/e2e/XL-023
R=/srv/qubes-lab/runs/completion-20261212/XL-023
mkdir -p "$D"
cp -r "$R/scripts/"* "$D/"

bash "$D/boot_vtd.sh" vtd1 xen44 release
PORT=$(cat "$D/vtd1/port")
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
scp -q -r -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P "$PORT" \
    "$D/xl023-hvm-normal" "$D/xl023-dm-normal" <email>:/opt/xtf/tests/
scp -q -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P "$PORT" \
    "$D/set_target.py" "$D/run_normal_suite.sh" <email>:/root/
ssh -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p "$PORT" <email> \
    "chmod +x /root/set_target.py /root/run_normal_suite.sh && /root/run_normal_suite.sh" < /dev/null

kill "$(cat "$D/vtd1/qemu.pid")" && rm -rf "$D"
```

- **Decisive lines, verbatim (`logs/xen44-release-normal.log`, `logs/xen44-debug-normal.log`, `logs/xen43-release-normal.log`):**

1. `xen44` release (`vtd1`, `dom0_boot_id = e0b85020-1deb-46e7-8f8a-d1c2ed2c6358`, `dom0_ksm_run = 0`):

```text
(XEN) [000000031e13f52c] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
(XEN) [    1.012194] Intel VT-d Interrupt Remapping enabled.
(XEN) [    1.016606] Intel VT-d Posted Interrupt not enabled.
...
[2026-12-21 14:21:19] HVM64 normal setup: slot=00:04.0 bar0=0xfeb00000 bar3=0xfeb50000 msix_cap=0xa0 status=0x80283
[2026-12-21 14:21:19] HVM64 normal MSI-X delivery ok: vec=0x60 delivered=1
[2026-12-21 14:21:19] Success: normal MSI-X passthrough interrupt delivered cleanly
[2026-12-21 14:21:19] Test result: SUCCESS
--- guest-xl023-dm-norm-1.log ---
[2026-12-21 14:21:19] PV64 stubdom normal lifecycle: target=d4 domctl_ver=0x18 pirq=55 map=0 bind=0 unbind=0 unmap=0
[2026-12-21 14:21:19] Success: sequential stubdom pt_irq lifecycle completed cleanly
[2026-12-21 14:21:19] Test result: SUCCESS
```

2. `xen44` debug (`vtd2`, `dom0_boot_id = 99b58ab3-3917-45d4-9fd3-7e681ac4c055`, `dom0_ksm_run = 0`, 3/3 `SUCCESS`):

```text
(XEN) [000000030d43d408] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 08:24:35 UTC 2026
[2026-12-21 14:23:35] HVM64 normal MSI-X delivery ok: vec=0x60 delivered=1
[2026-12-21 14:23:35] PV64 stubdom normal lifecycle: target=d3 domctl_ver=0x18 pirq=55 map=0 bind=0 unbind=0 unmap=0
[2026-12-21 14:23:46] HVM64 normal MSI-X delivery ok: vec=0x60 delivered=1
[2026-12-21 14:23:46] PV64 stubdom normal lifecycle: target=d5 domctl_ver=0x18 pirq=55 map=0 bind=0 unbind=0 unmap=0
[2026-12-21 14:23:57] HVM64 normal MSI-X delivery ok: vec=0x60 delivered=1
[2026-12-21 14:23:57] PV64 stubdom normal lifecycle: target=d7 domctl_ver=0x18 pirq=55 map=0 bind=0 unbind=0 unmap=0
```

3. `xen43` release (`vtd3`, `dom0_boot_id = 42e0d2d1-59cb-4a6c-bc34-1b7e0da0490e`, `dom0_ksm_run = 0`, 3/3 `SUCCESS`):

```text
(XEN) [0000000309d62bd6] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026
[2026-12-21 14:24:51] HVM64 normal MSI-X delivery ok: vec=0x60 delivered=1
[2026-12-21 14:24:51] PV64 stubdom normal lifecycle: target=d3 domctl_ver=0x17 pirq=55 map=0 bind=0 unbind=0 unmap=0
[2026-12-21 14:25:02] HVM64 normal MSI-X delivery ok: vec=0x60 delivered=1
[2026-12-21 14:25:02] PV64 stubdom normal lifecycle: target=d5 domctl_ver=0x17 pirq=55 map=0 bind=0 unbind=0 unmap=0
[2026-12-21 14:25:13] HVM64 normal MSI-X delivery ok: vec=0x60 delivered=1
[2026-12-21 14:25:13] PV64 stubdom normal lifecycle: target=d7 domctl_ver=0x17 pirq=55 map=0 bind=0 unbind=0 unmap=0
```

- **Normal-use check:** `test-pv64-example`, `test-hvm64-example`, and 3 sequential cycles of `xl023-hvm-normal` + `xl023-dm-normal` passed `SUCCESS` on `xen44` release (`3/3`), `xen44` debug (`3/3`), and `xen43` release (`3/3`).
- **Evidence tier:** Source verification (`r44` and `r43`), live VT-d `xl info`/`xl dmesg` configuration check (`iommu_intpost = false` on nested `xen44`/`xen43` and bare-metal `perf3bm`/`perf2bm`), and live sequential normal-use XTF passthrough execution (`3/3` across `xen44` release, `xen44` debug, and `xen43` release); concurrent bind/unbind crash race trigger **not executed** (`blocked`).
