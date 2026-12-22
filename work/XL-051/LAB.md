# XL-051 Lab Verification Report: X44-0005-03

skills loaded: clear-human-communication 2026-12-22T04:27Z

## X44-0005-03 (`xen/arch/x86/domctl.c:638` in `r44`, `:556` in `r43`; `xen/drivers/passthrough/x86/hvm.c:273-278`)

LAB X44-0005-03: blocked model-safety-policy (functional physical-CPU softirq livelock / pcidevs_lock DoS PoC generation and execution prohibited; passive bare-metal Qubes OS 4.3.2 IOMMU configuration, r44/r43 source invariants, and normal-use VT-d MSI-X passthrough baseline verified)

Generating and running an active unprivileged stub-domain hypercall loop (`XEN_DOMCTL_bind_pt_irq`) paired with high-rate interrupt traffic to livelock a physical CPU inside `pt_irq_create_bind()` while holding `pcidevs_lock` was declined under the active model safety policy prohibiting functional Denial-of-Service PoC generation (and triggered an upstream provider usage-policy stop). No live livelock trigger was executed, and no DoS trigger scripts were retained.

Every passive precondition, source invariant, and normal-use PCI MSI-X passthrough baseline check that does not trigger a host hang was verified across `r44` (`Xen 4.22.0`), `r43` (`Xen 4.19.6`), and bare-metal Qubes OS 4.3.2 hosts (`perf3bm`, `perf2bm`, `amd1bm`):

1. **Qubes OS 4.3.2 bare-metal Posted Interrupt status (`logs/baremetal-iommu-ref.log`):** Read-only checks on Intel Xeon E-2386G (`perf3bm`, `perf2bm`) and AMD Ryzen 7 9700X Zen 5 (`amd1bm`) confirm `I/O virtualisation enabled`, `Interrupt remapping enabled`, and `Intel VT-d Posted Interrupt not enabled` (`iommu_intpost == false` under Qubes default `xen_commandline`, which does not pass `iommu=intpost`). Because `iommu_intpost` is `false`, `pirq_dpci->gmsi.posted` stays `false` (`xen/drivers/passthrough/x86/hvm.c:369-378`), `hvm_migrate_pirq()` (`xen/arch/x86/hvm/hvm.c:473-492`) affine-routes the physical MSI/MSI-X descriptor to `cpumask_of(v->processor)`, and every device MSI/MSI-X interrupt enters `do_IRQ_guest()` -> `hvm_do_IRQ_dpci()` -> `raise_softirq_for()` (`hvm.c:73-87, 765-779`).
2. **Normal-use VT-d + `e1000e` MSI-X passthrough baseline on `r44` and `r43` (`logs/xen44-passive-normal.log`, `logs/xen43-passive-normal.log`):** Stock `xenlab` VMs omit an emulated IOMMU (`I/O virtualisation disabled`, where `is_iommu_enabled(d)` is `false` and `XEN_DOMCTL_bind_pt_irq` returns `-ESRCH`). On private throwaway QEMU 8.2.2 overlays backed by read-only `xen44.qcow2` and `xen43.qcow2` with `-machine q35,accel=kvm,kernel-irqchip=split,mem-merge=off -device intel-iommu,intremap=off,caching-mode=on` and `iommu=force,no-intremap` (needed in QEMU 8.2.2 because `intremap=on` with split irqchip drops Xen IO-APIC vector `0x99` during dom0 boot), Xen enables `hvm_directio`, passes an emulated `e1000e` NIC (`01:00.0`, `8086:10d3`) through to a 2-vCPU HVM Linux guest (`normal-hvm`), binds three `PCI-MSI/-X` vectors (`IRQ 39..41 -> d3: 55..53(-M-)`), delivers RX/TX MSI-X interrupts for a single ICMP echo check (`NORMAL_PING_OK`), and completes `xl pci-detach` and `xl destroy` cleanly alongside stock XTF `test-hvm64-example` and `test-pv64-example`.
3. **Source-level permission, locking, and softirq-drain invariants (`r44` and `r43`):**
   - **Stub-domain permission path:** Under Qubes default `!CONFIG_XSM` (`xen/include/xsm/dummy.h:93-95, 157, 470`), `XEN_DOMCTL_bind_pt_irq` checks `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` (`currd->target == d`) and `irq_access_permitted(currd, irq)` (`r44` `domctl.c:624-635`; `r43` `domctl.c:542-553`). An unprivileged PV64 device-model stub domain (`currd`, where `currd->target == d`) receives `irq_access_permitted(currd, irq)` on dynamically allocated MSI/MSI-X IRQs (`irq >= nr_irqs_gsi`) when it maps the PIRQ via `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI` / `MAP_PIRQ_TYPE_MULTI_MSI`): `physdev_map_pirq()` checks `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`xen/arch/x86/physdev.c:112`) and calls `allocate_and_map_msi_pirq()` -> `create_irq(NUMA_NO_NODE, true)` (`xen/arch/x86/irq.c:3036`), which executes `irq_permit_access(currd, irq)` at `irq.c:305`.
   - **Locking and ring-0 interrupt return:** `XEN_DOMCTL_bind_pt_irq` acquires `read_lock(&currd->caps_lock)` and `pcidevs_lock()` (`r44` `domctl.c:632, 638`; `r43` `domctl.c:550, 556`) with local IRQs enabled before calling `pt_irq_create_bind(d, bind)`. If the bound MSI/MSI-X interrupt arrives on the same pCPU while executing in Xen ring 0 before `pt_pirq_softirq_active(pirq_dpci)` (`hvm.c:273` in both `r44` and `r43`), `raise_softirq_for()` sets `STATE_SCHED` on `pirq_dpci->state`, links `pirq_dpci->softirq_list` onto `this_cpu(dpci_list)`, and raises `HVM_DPCI_SOFTIRQ` (`hvm.c:73-87`). On interrupt return, `ret_from_intr` (`r44` `xen/arch/x86/x86_64/entry.S:701-704`; `r43` `entry.S:668-671`) tests `UREGS_cs(%rsp)` against `$3` and jumps directly to `restore_all_xen` without running softirqs.
   - **Unbounded spin before `irq_type` switch:** `pt_irq_create_bind()` checks `if ( pt_pirq_softirq_active(pirq_dpci) ) { write_unlock(&d->event_lock); cpu_relax(); goto restart; }` at `hvm.c:273-278` ahead of `switch ( pt_irq_bind->irq_type )` (`hvm.c:280`), so rebinding an already-mapped MSI/MSI-X PIRQ enters the spin check even if `gvec` and `gflags` are unchanged. Because `dpci_softirq()` drains only `per_cpu(dpci_list, cpu)` (`hvm.c:1075`) and `pt_pirq_softirq_reset()` in `pt_irq_destroy_bind()` requires `pcidevs_lock()`, no other CPU can clear `STATE_SCHED` while the spinning pCPU stays in ring 0 holding `pcidevs_lock()` and `currd->caps_lock`.
   - **Existing defensive pattern in the same file:** `pci_clean_dpci_irq()` (`r44` `hvm.c:1035`; `r43` `hvm.c:1032`) avoids spinning on `pt_pirq_softirq_active(pirq_dpci)` by returning `-ERESTART` so hypercall continuation unwinds locks and drains softirqs on exit from Xen.

No fix was written. All temporary QEMU VMs and `/srv/qubes-lab/tmp-XL-051` on `aws` were removed (`logs/cleanup-verify.log`).

### Where it ran

- **Source inspection (`aws2`):** `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43`.
- **Nested KVM lab host (`aws`):** `hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Intel Xeon 6527P (48 vCPUs), QEMU `8.2.2` (`Debian 1:8.2.2+ds-0ubuntu1.20`), running two sequential throwaway overlays via `scripts/passive_normal_check.sh`:
  - `XL-051-xen44` (`xen44 release`, `dom0_boot_id=d391f710-ee4f-4967-a2db-fc9e460714df`, `logs/xen44-passive-normal.log`).
  - `XL-051-xen43` (`xen43 release`, `dom0_boot_id=0c00a2a5-9beb-43fa-9dd4-d5b6cf1ae4d5`, `logs/xen43-passive-normal.log`).
- **Bare-metal Qubes OS 4.3.2 read-only reference checks (`logs/baremetal-iommu-ref.log`):**
  - `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, Intel Xeon E-2386G).
  - `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, Intel Xeon E-2386G, exact `r43` hypervisor package).
  - `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, AMD Ryzen 7 9700X Zen 5, exact `r43` hypervisor package).
  - No bare-metal locks, packages, or domains were modified.
- **Kit differences vs a Qubes OS machine:**
  - Stock `xenlab` lacks an IOMMU and assignable PCI NIC, so `scripts/passive_normal_check.sh` attaches QEMU `-device intel-iommu,intremap=off,caching-mode=on` (`iommu=force,no-intremap`) and `-device e1000e` (`01:00.0`) over read-only `xen44.qcow2` / `xen43.qcow2`.
  - Dom0 runs Debian 13.8 (`Linux 6.12.122+deb13-amd64`, `gcc 14.2.0-19`) with `xl` and dom0 `qemu-xen` rather than Fedora 41 RPMs (`gcc 14.3.1`), `qubesd`/`libvirt`, and a `linux-stubdom` device model.

### Versions

- `XL-051-xen44` (`logs/xen44-passive-normal.log`):
  - `xl info`: `xen_version : 4.22.0` (`r44`: `RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
  - Dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64 GNU/Linux` (`rpm -q xen-hypervisor`: N/A on Debian kit).
- `XL-051-xen43` (`logs/xen43-passive-normal.log`):
  - `xl info`: `xen_version : 4.19.6` (`r43`: `RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
  - Dom0 kernel: `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64 GNU/Linux` (`rpm -q xen-hypervisor`: N/A on Debian kit).
- Bare-metal Qubes OS 4.3.2 read-only references (`logs/baremetal-iommu-ref.log`):
  - `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64`, `xen_version : 4.19.6`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`.
  - `perf2bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen_version : 4.19.6`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`.
  - `amd1bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen_version : 4.19.6`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`.

### KSM state

- Outer lab host `aws` (`xenlab`): `/sys/kernel/mm/ksm/run = 0` (QEMU started with `mem-merge=off`).
- `XL-051-xen44` dom0: `/sys/kernel/mm/ksm/run = 0`.
- `XL-051-xen43` dom0: `/sys/kernel/mm/ksm/run = 0`.
- Bare-metal Qubes OS 4.3.2 dom0s (`perf3bm`, `perf2bm`, `amd1bm`): `/sys/kernel/mm/ksm/run = 0`.

### Commands

Read-only bare-metal Qubes OS 4.3.2 IOMMU / Posted Interrupt check and nested `xen44` / `xen43` normal-use VT-d MSI-X passthrough baseline (`R=/srv/qubes-lab/runs/completion-20261212/XL-051` on `aws`):

```bash
ssh perf3bm 'cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run; rpm -q xen-hypervisor; xl info | grep -E "^(xen_version|xen_commandline|virt_caps|build_id)"; xl dmesg | grep -iE "Intel VT-d|I/O virtual|Interrupt Remap|Posted Interrupt"'
ssh perf2bm 'cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run; rpm -q xen-hypervisor; zgrep -h -iE "Intel VT-d|I/O virtual|Interrupt [Rr]emap|Posted Interrupt" /var/log/xen/console/hypervisor.log* | tail -n 12'
ssh amd1bm  'cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run; rpm -q xen-hypervisor; zgrep -h -iE "AMD-Vi|I/O virtual|Interrupt [Rr]emap" /var/log/xen/console/hypervisor.log* | tail -n 12'

R=/srv/qubes-lab/runs/completion-20261212/XL-051
bash "$R/scripts/passive_normal_check.sh" xen44
bash "$R/scripts/passive_normal_check.sh" xen43
```

### Decisive lines, verbatim

1. **Bare-metal Qubes OS 4.3.2 default IOMMU and `iommu_intpost` state (`logs/baremetal-iommu-ref.log`):**

```text
=== BARE-METAL HOST: perf3bm (read-only) ===
hostname=perf3bm
boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
ksm_run=0
xen-hypervisor-4.19.6-7.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1
xen_version            : 4.19.6
(XEN) Intel VT-d Queued Invalidation enabled.
(XEN) Intel VT-d Interrupt Remapping enabled.
(XEN) Intel VT-d Posted Interrupt not enabled.
(XEN) Intel VT-d Shared EPT tables enabled.
(XEN) I/O virtualisation enabled
(XEN) Interrupt remapping enabled

=== BARE-METAL HOST: perf2bm (read-only) ===
boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8
ksm_run=0
xen-hypervisor-4.19.6-9.fc41.x86_64
[2026-12-10 11:31:40] (XEN) Intel VT-d Interrupt Remapping enabled.
[2026-12-10 11:31:40] (XEN) Intel VT-d Posted Interrupt not enabled.
[2026-12-10 11:31:40] (XEN) I/O virtualisation enabled

=== BARE-METAL HOST: amd1bm (read-only) ===
boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93
ksm_run=0
xen-hypervisor-4.19.6-9.fc41.x86_64
[2026-12-17 22:31:16] (XEN) AMD-Vi: IOMMU 0 Enabled.
[2026-12-17 22:31:16] (XEN) I/O virtualisation enabled
[2026-12-17 22:31:16] (XEN) Interrupt remapping enabled
```

2. **`xen44 release` (`r44`, Xen `4.22.0`) VT-d + `e1000e` MSI-X normal-use baseline (`logs/xen44-passive-normal.log`):**

```text
outer_hostname=xenlab
outer_boot_id=843bd23c-1911-4b25-977e-80b053fa9928
outer_ksm_run=0
dom0_boot_id=d391f710-ee4f-4967-a2db-fc9e460714df
dom0_ksm_run=0
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.22.0
build_id               : 1732212c769a56f201d9028c8c9b09debda9d5bd
(XEN) [    0.243820] Intel VT-d Posted Interrupt not enabled.
(XEN) [    0.245477] I/O virtualisation enabled
Combined test results:
test-hvm64-example                       SUCCESS
test-pv64-example                        SUCCESS
NORMAL_PING_OK seq=2 bytes=84
           CPU0       CPU1       
 60:          9          0  PCI-MSIX-0000:00:04.0   0-edge      eth0-rx-0
 61:          0          7  PCI-MSIX-0000:00:04.0   1-edge      eth0-tx-0
 62:          2          0  PCI-MSIX-0000:00:04.0   2-edge      eth0
NORMAL_HVM_DONE
(XEN) [   18.650639]    IRQ:  39 vec:9a PCI-MSI/-X      status=010 aff:{3}/{3} in-flight=0 d3: 55(-M-)
(XEN) [   18.652114]    IRQ:  40 vec:aa PCI-MSI/-X      status=010 aff:{3}/{3} in-flight=0 d3: 54(-M-)
(XEN) [   18.653603]    IRQ:  41 vec:ba PCI-MSI/-X      status=010 aff:{3}/{3} in-flight=0 d3: 53(-M-)
NORMAL_PCI_DETACH_OK domid=3
NORMAL_HVM_DESTROY_OK
```

3. **`xen43 release` (`r43`, Xen `4.19.6`) VT-d + `e1000e` MSI-X normal-use baseline (`logs/xen43-passive-normal.log`):**

```text
dom0_boot_id=0c00a2a5-9beb-43fa-9dd4-d5b6cf1ae4d5
dom0_ksm_run=0
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6
build_id               : 0197736936f768bd466f80b4a49c0c845a8c27c2
(XEN) [    0.249305] Intel VT-d Posted Interrupt not enabled.
(XEN) [    0.250991] I/O virtualisation enabled
Combined test results:
test-hvm64-example                       SUCCESS
test-pv64-example                        SUCCESS
NORMAL_PING_OK seq=2 bytes=84
           CPU0       CPU1       
 60:          8          0  PCI-MSIX-0000:00:04.0   0-edge      eth0-rx-0
 61:          0          5  PCI-MSIX-0000:00:04.0   1-edge      eth0-tx-0
 62:          2          0  PCI-MSIX-0000:00:04.0   2-edge      eth0
NORMAL_HVM_DONE
(XEN) [   26.154305]    IRQ:  39 vec:6b PCI-MSI/-X      status=010 aff:{0}/{0} in-flight=0 d3: 55(-M-)
(XEN) [   26.155750]    IRQ:  40 vec:4b PCI-MSI/-X      status=030 aff:{2}/{2} in-flight=0 d3: 54(-M-)
(XEN) [   26.157230]    IRQ:  41 vec:5b PCI-MSI/-X      status=030 aff:{2}/{2} in-flight=0 d3: 53(-M-)
NORMAL_PCI_DETACH_OK domid=3
NORMAL_HVM_DESTROY_OK
```

### Normal-use check

- Stock XTF `test-hvm64-example` (`SUCCESS`) and `test-pv64-example` (`SUCCESS`) passed on both `XL-051-xen44` and `XL-051-xen43`.
- Normal 2-vCPU HVM guest PCI passthrough of `01:00.0` (`e1000e` in MSI-X mode `IntMode=2`), single ICMP echo (`NORMAL_PING_OK`), `xl pci-detach` (`NORMAL_PCI_DETACH_OK`), and `xl destroy` (`NORMAL_HVM_DESTROY_OK`) passed on both `XL-051-xen44` and `XL-051-xen43`.

### Evidence tier

- Passive bare-metal Qubes OS 4.3.2 & nested VT-d configuration verification + live normal-use HVM MSI-X passthrough baseline + static `r44`/`r43` source invariant verification (active physical-CPU livelock DoS PoC blocked by model safety policy).
