# XL-016 lab results: X44-0155-01, V-016-01, V-016-02

Summary of outcomes:
- `X44-0155-01` (`xen/drivers/passthrough/amd/iommu_init.c:1580-1593`, `amd_iommu_suspend()`): **reproduced** on unmodified stock `xen44` release (3/3 fresh-boot ACPI S3 runs + 1/1 ACPI S5 poweroff run) and unmodified stock `xen43` release (1/1 ACPI S3 run) under emulated AMD-Vi (`QEMU 8.2.2` TCG `-cpu EPYC,-monitor,-smap -device amd-iommu,intremap=on`, `iommu=force,verbose`). On every run, `IOMMU_CONTROL` (`0xfed80018`) dropped from `0x000000000001f40f` (`IommuEn=1`) to `0x0000000000000402` (`IommuEn=0`) despite `force_iommu=1`, while `00:04.0` (`xen-pciback`) retained `PCI_COMMAND = 0x0006` (`BusMaster=1`). Contrast on identical stock `xen44` release with Intel VT-d (`iommu=force,verbose`): `DMAR_GSTS_REG` (`0xfed9001c`) went `0xc7000000 -> 0xc1000000`, keeping `TES=1` (translation enabled).
- `V-016-01` (`xen/drivers/passthrough/vtd/qinval.c:157`, `queue_invalidate_wait()`): **reproduced (reentrancy and shared `poll_slot` path, 3/3 runs; premature `IQH` lag not observable on QEMU synchronous VT-d)** on `xen44` release with read-only diagnostic instrumentation (nested KVM Intel VT-d, `iommu=force,verbose`). Concurrent PV64 IOTLB flushes on pCPU 1 and `virtio-blk` MSI-X IRQ affinity migrations produced **56 live `depth=2` hard-IRQ reentries** across 3 runs (+16, +13, +27) sharing the identical `this_poll_slot` machine address (`saddr=0x178e2d3a0 == outer_saddr=0x178e2d3a0`), with verbatim Xen call trace confirming `do_IRQ -> ack_maskable_msi_irq -> move_native_irq -> move_masked_irq -> set_msi_affinity -> write_msi_msg -> msi_msg_write_remap_rte -> iommu_flush_iec_index -> queue_invalidate_iec_sync -> queue_invalidate_wait` interrupting outer `queue_invalidate_wait -> _spin_unlock_irqrestore`. Because QEMU 8.2.2 `intel-iommu` retires QI descriptors synchronously inside the `DMAR_IQT_REG` MMIO write (`sync_done=239003`, `async_pend=0`, `spin_iters=0`), premature wait-loop exit with `DMAR_IQH_REG` lagging behind an in-flight descriptor requires dedicated bare-metal asynchronous Intel VT-d hardware.
- `V-016-02` (`xen/arch/x86/msi.c:1120`, `__pci_disable_msix()`): **reproduced** on unmodified stock `xen44` release (4 of 5 fresh boots: initial 300-iter run, 2/3 at 1500 iters, 1/1 at 3000 iters; normal-use sequential control clean) and unmodified stock `xen43` release (1/1 at 3000 iters), plus exact read-only diagnostic attribution on `xen44` confirming `__pci_disable_msix()` itself was the first site to capture and write `host_maskall=1` (`irq=35 ctrl=0x4004`). After the race, `setpci -s 00:04.0 a2.w=0004` reads back `4004` (`PCI_MSIX_FLAGS_MASKALL` forced) and reassigning `0000:00:04.0` to a fresh HVM guest fails with `-EBUSY` (`assign (0000:00:04.0) failed (-16)`).

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6975P-C, `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run = 0`, QEMU `8.2.2` (`1:8.2.2+ds-0ubuntu1.20`) |
| Base images used (read-only) | `/srv/qubes-lab/xenlab/images/xen44.qcow2` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches) and `xen43.qcow2` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), Debian 13.8 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`, `mem-merge=off`, dom0 KSM `0`. (`rpm -q xen-hypervisor` is N/A on Debian kit dom0.) |
| Bare-metal Qubes OS 4.3.2 hosts checked (read-only) | `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, KSM `0`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, Intel VT-d QI+IR), `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM `0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, Intel VT-d QI+IR), `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`, KSM `0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, AMD-Vi). No bare-metal locks, packages, or hypervisors were modified. |
| Kit differences vs Qubes OS | (1) `xenlab` default VMs have no emulated IOMMU, so overlays backed by `xen44.qcow2`/`xen43.qcow2` were booted via `scripts/vm.sh` under `/srv/e2e/XL-016/` with QEMU `-device intel-iommu,intremap=on,caching-mode=on,snoop-control=on` (KVM) or `-device amd-iommu,intremap=on` (TCG `-cpu EPYC,-monitor,-smap`, emulated CPU/IOMMU, not real AMD silicon). (2) dom0 is Debian + `xl` + in-dom0 `qemu-xen`, rather than Qubes dom0 + `libvirt`/`qubesd` + PV stubdomain (the Xen hypercalls `XENPF_enter_acpi_sleep`, `PHYSDEVOP_unmap_pirq`, `_msixtbl_write`, and VT-d QI paths are identical). (3) Compiler is Debian GCC 14.2.0 instead of Fedora GCC 14.3.1. |
| Cleanup | All four VMs started by this lane (`amd-r44`, `amd-r43`, `vtd-r44`, `vtd-r43`) were stopped and `/srv/e2e/XL-016` was deleted (`ps -ef` shows zero `xl016` QEMU processes; `/srv/e2e/XL-016` absent). |

---

LAB X44-0155-01: reproduced

### Where it ran
- Emulated AMD-Vi VM on `aws` (`scripts/vm.sh`, QEMU 8.2.2 `-machine q35,kernel-irqchip=split,mem-merge=off -accel tcg,tb-size=512 -cpu EPYC,-monitor,-smap -smp 2 -m 4096 -mem-prealloc -device amd-iommu,intremap=on -device edu,bus=pcie.0,addr=0x4 -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x5 -no-shutdown`). **Emulated AMD EPYC CPU and emulated AMD-Vi under QEMU TCG, not real AMD hardware.**
- Control comparison on nested KVM Intel VT-d (`vtd-r44`, unmodified stock `xen44` release with `-device intel-iommu,intremap=on,caching-mode=on,snoop-control=on`).

### Versions and Xen command line (from `serial.log`)
- Stock `xen44` release (`amd-r44`, unmodified):
  - `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026`
  - `build-id: 4d65352013e26a85327393fa0e6cd257e0600d1b`
  - `Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force,verbose smap=0`
  - Fresh-boot `dom0_boot_id`s: S3 run 1 `36133cee-3c96-4fd8-b417-aeed1fefc841`, S3 run 2 `cfad163e-41a0-45c6-b788-b2982de07033`, S3 run 3 `b2edeb21-afb8-4b28-b16e-faad7e642b71`, S5 run `f4fefa9c-1e0e-458c-9f51-bd60d7ad20c9`.
- Stock `xen43` release (`amd-r43`, unmodified):
  - `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026`
  - `build-id: 2b40b081744b307f192b91d250575de2a446fa9b`
  - `Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force,verbose smap=0`
  - `dom0_boot_id`: `33e4d266-8fc5-4340-9631-cc2853fc3221`.
- `rpm -q xen-hypervisor`: N/A (Debian 13.8 kit dom0).

### KSM state
- `aws` host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, dom0 `/sys/kernel/mm/ksm/run = 0` on all runs.

### Commands (to reproduce or test a fix)
```bash
# On aws (requires scripts/vm.sh and scripts/run_x44_0155_01_3x.py from R/XL-016/scripts/):
mkdir -p /srv/e2e/XL-016/scripts /srv/e2e/XL-016/logs
cp R/XL-016/scripts/vm.sh /srv/e2e/XL-016/vm.sh
cp R/XL-016/scripts/run_x44_0155_01_3x.py /srv/e2e/XL-016/scripts/
python3 /srv/e2e/XL-016/scripts/run_x44_0155_01_3x.py
# Fix criterion: with iommu=force (force_iommu=1), DURING S3 and DURING S5
# HMP xp /1gx 0xfed80018 must keep bit 0 (IommuEn) = 1 instead of dropping to 0x402.
```

### Decisive lines verbatim
Pre-suspend DMA isolation check while `IommuEn=1` (`0000:00:04.0` `edu` assigned to paused PV64 `d3`, unmapped HPA `0x00011000`):
```
0000000000011000: 0x7ff6acc87ffd4660 0x7ffd41a500000000
edu id=0x010000ed triggered src=0x40000 dst=0x11000 cnt=32 cmd=0x3
amdvi_translation_result devid: 00:04.0 gpa 0x11000 hpa 0x0
0000000000011000: 0x7ff6acc87ffd4660 0x7ffd41a500000000
```

Stock `xen44` release (`logs/x44-0155-01-xen44-3x.log`, `logs/x44-0155-01-amd-r44-s5-serial.log`):
```
================ S3 RUN 1/3 (fresh boot) ================
BEFORE S3 pci_cmd(setpci): 0006
BEFORE S3 ctrl(0xfed80018): 00000000fed80018: 0x000000000001f40f
BEFORE S3 ecam(0xb0020000): 00000000b0020000: 0x11e81234 0x00100006
DURING S3 status          : VM status: paused (suspended)
DURING S3 ctrl(0xfed80018): 00000000fed80018: 0x0000000000000402
DURING S3 ecam(0xb0020000): 00000000b0020000: 0x11e81234 0x00100006
AFTER  S3 ctrl(0xfed80018): 00000000fed80018: 0x000000000001f40f

================ S3 RUN 2/3 (fresh boot) ================
BEFORE S3 ctrl(0xfed80018): 00000000fed80018: 0x000000000001f40f
DURING S3 status          : VM status: paused (suspended)
DURING S3 ctrl(0xfed80018): 00000000fed80018: 0x0000000000000402
DURING S3 ecam(0xb0020000): 00000000b0020000: 0x11e81234 0x00100006

================ S3 RUN 3/3 (fresh boot) ================
BEFORE S3 ctrl(0xfed80018): 00000000fed80018: 0x000000000001f40f
DURING S3 status          : VM status: paused (suspended)
DURING S3 ctrl(0xfed80018): 00000000fed80018: 0x0000000000000402
DURING S3 ecam(0xb0020000): 00000000b0020000: 0x11e81234 0x00100006

================ S5 POWEROFF CHECK (fresh boot) ================
BEFORE S5 ctrl(0xfed80018): 00000000fed80018: 0x000000000001f40f
DURING S5 status          : VM status: paused (shutdown)
DURING S5 ctrl(0xfed80018): 00000000fed80018: 0x0000000000000402
DURING S5 ecam(0xb0020000): 00000000b0020000: 0x11e81234 0x00100006
(XEN) [   58.680622] Preparing system for ACPI S5 state.
(XEN) [   58.790876] Entering ACPI S5 state.
```

Stock `xen43` release cross-check (`logs/x44-0155-01-xen43.log`):
```
BEFORE S3 ctrl(0xfed80018): 00000000fed80018: 0x000000000001f40f
DURING S3 status          : VM status: paused (suspended)
DURING S3 ctrl(0xfed80018): 00000000fed80018: 0x0000000000000402
DURING S3 ecam(0xb0020000): 00000000b0020000: 0x11e81234 0x00100006
AFTER  S3 ctrl(0xfed80018): 00000000fed80018: 0x000000000001f40f
```

Intel VT-d control on identical stock `xen44` release (`vtd-r44`, `iommu=force,verbose`, `logs/x44-0155-01-vtd-r44-control-trace.log`):
```
vtd-r44 BEFORE S3 DMAR_GSTS_REG (0xfed9001c): 00000000fed9001c: 0xc7000000
vtd-r44 DURING S3 info status: VM status: paused (suspended)
vtd-r44 DURING S3 DMAR_GSTS_REG (0xfed9001c): 00000000fed9001c: 0xc1000000
vtd_reg_write_gcmd status 0xc7000000 value 0xc5000000
vtd_reg_write_gcmd status 0xc5000000 value 0xc1000000
```
Bit 31 (`TES`, Translation Enable Status) stayed `1` on VT-d while bit 0 (`IommuEn`) dropped to `0` on AMD-Vi.

### Normal-use check
- `test-pv64-example` passed (`SUCCESS`) on both `amd-r44` and `amd-r43` (note: HVM guests hang under QEMU TCG `-cpu EPYC` without nested NPT/SVM because Qubes disables shadow paging).
- ACPI S3 suspend + `system_wakeup` resumed cleanly on `amd-r44`, `amd-r43`, and `vtd-r44`, restoring `IOMMU_CONTROL = 0x1f40f` after resume.

### Evidence tier and caveats
- Live execution of unmodified stock `xen44` (`4.22.0`) and `xen43` (`4.19.6`) release hypervisors under QEMU TCG emulated AMD EPYC + emulated QEMU `amd-iommu` (not real AMD hardware).
- QEMU 8.2.2's `amd-iommu` does not advertise `xt_sup`/`ga_sup`, so `force_iommu=1` was set explicitly via `iommu=force` on the Xen command line (on modern AMD Zen 2+ Qubes hosts, x2APIC+XT sets `force_iommu=1` automatically at `xen/arch/x86/apic.c:845`).
- Live untranslated DMA overwrite of host RAM specifically during the sub-millisecond window between `amd_iommu_suspend()` and `acpi_enter_sleep_state()` was not timed inside QEMU (QEMU stops device timers upon entering `paused (suspended)` / `paused (shutdown)`). What is directly observed live is: (a) AMD-Vi blocks unmapped `edu` DMA to `0x11000` while `IommuEn=1`, (b) `amd_iommu_suspend()` clears `IommuEn` from `1` to `0` (`0x1f40f -> 0x402`) across S3 and S5 despite `force_iommu=1` while `PCI_COMMAND_MASTER` stays `1` on `00:04.0`, and (c) Intel VT-d keeps `TES=1` (`0xc1000000`) on the identical `iommu=force` S3 path.

---

LAB V-016-01: reproduced

### Where it ran
- Nested KVM Intel VT-d VM on `aws` (`vtd-r44`, QEMU 8.2.2 `-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu host,+vmx,+invtsc -smp 4 -m 4096 -mem-prealloc -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x4 -device edu,bus=pcie.0,addr=0x5`).
- `xen44` release hypervisor built with read-only diagnostic counters and `WARN()` in `xen/drivers/passthrough/vtd/qinval.c` (`scripts/apply_diag_r44.py`, zero changes to Xen's locking, IRQ state, or QI logic).

### Versions and Xen command line (from `serial.log`)
- Diagnostic `xen44` release (`vtd-r44`, `logs/v-016-01-vtd-r44-diag-serial.log`):
  - `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 14:18:21 UTC 2026`
  - `build-id: 00cb3a271b9dbf6b2fbff5f5b8cce12cfd2a38fd`
  - `Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force,verbose`
  - `Switched to APIC driver x2apic_mixed`, `Intel VT-d Queued Invalidation enabled.`, `Intel VT-d Interrupt Remapping enabled.`
  - `dom0_boot_id`: `a127cdbc-187a-4e43-90b9-485d22867df0`.
- `r43` source equivalence verified: `xen/drivers/passthrough/vtd/qinval.c:153-214` (`queue_invalidate_wait()`) is byte-identical in `r43` and `r44`.

### KSM state
- `aws` host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, dom0 `/sys/kernel/mm/ksm/run = 0`.

### Commands (to reproduce or test a fix)
```bash
# On aws (using scripts/vm.sh, scripts/apply_diag_r44.py, scripts/xl016-qi-iotlb/):
/srv/e2e/XL-016/vm.sh start vtd-r44 vtd xen44 release 22510 "iommu=force,verbose"
/srv/e2e/XL-016/vm.sh copy vtd-r44 R/XL-016/scripts/apply_diag_r44.py /root/apply_diag_r44.py
/srv/e2e/XL-016/vm.sh copy vtd-r44 R/XL-016/scripts/xl016-qi-iotlb /opt/xtf/tests/xl016-qi-iotlb
/srv/e2e/XL-016/vm.sh ssh vtd-r44 "python3 /root/apply_diag_r44.py && make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/release -j4 && cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz && make -C /opt/xtf -j4 TESTS=tests/xl016-qi-iotlb" < /dev/null
/srv/e2e/XL-016/vm.sh reboot vtd-r44 release

# Inside dom0: bind 0000:00:05.0 to pciback, run direct 4K reads on /dev/vda while
# toggling virtio1-req.* MSI-X /proc/irq/<N>/smp_affinity between 2 (pCPU 1) and 4 (pCPU 2),
# and run 3x:
cd /opt/xtf && ./xtf-runner --results-mode=logfile test-pv64-xl016-qi-iotlb
xl debug-keys X && xl dmesg | grep -E 'XL016-V01601|Xen call trace'
# Fix criterion: either nested=0 (IRQs kept disabled across wait / non-reentrant) or
# distinct per-invocation / monotonic wait slots so inner and outer never share binary 0/1 poll_slot.
```

### Decisive lines verbatim
From `logs/v-016-01-xen44-diag.log` and `logs/v-016-01-trace-and-v-016-02-attr.log`:
```
(XEN) [   83.614986] XL016-V01601-STATS: total=181 in_irq=18 nested=0 sync_done=181 async_pend=0 premature=0 spin_iters=0
(XEN) [   84.501451] XL016-V01601-NESTED: hit=1 cpu=1 depth=2 in_irq=1 irqs_on=0 outer_irq_en=1 saddr=0x178e2d3a0 outer_saddr=0x178e2d3a0 pre_slot=1 outer_idx=211 iqh=0xd50 iqt=0xd50
(XEN) [   84.797360] Xen call trace:
(XEN) [   84.800445]    [<ffff82d04020927d>] R qinval.c#queue_invalidate_wait.constprop.0.cold+0x124/0x163
(XEN) [   84.809227]    [<ffff82d04026ebbc>] S qinval.c#queue_invalidate_iec_sync+0xdc/0xf9
(XEN) [   84.816766]    [<ffff82d04026f1d1>] S iommu_flush_iec_index+0x11/0x18
(XEN) [   84.823239]    [<ffff82d04026fea8>] S msi_msg_write_remap_rte+0x258/0x7d5
(XEN) [   84.830060]    [<ffff82d04030b55b>] S msi.c#write_msi_msg+0x3b/0x17b
(XEN) [   84.836438]    [<ffff82d04030b70a>] S set_msi_affinity+0x6a/0x77
(XEN) [   84.842548]    [<ffff82d04030f5e5>] S move_masked_irq+0x55/0x7c
(XEN) [   84.848522]    [<ffff82d04030f642>] S move_native_irq+0x32/0x47
(XEN) [   84.854555]    [<ffff82d04030aac5>] S msi.c#ack_maskable_msi_irq+0x15/0x49
(XEN) [   84.861442]    [<ffff82d040310b36>] S do_IRQ+0xa6/0x52f
(XEN) [   84.866817]    [<ffff82d040201a65>] S common_interrupt+0x135/0x142
(XEN) [   84.873078]    [<ffff82d04023ba70>] S _spin_unlock_irqrestore+0x30/0x35
(XEN) [   84.879743]    [<ffff82d04026e8c3>] S qinval.c#queue_invalidate_wait.constprop.0+0x1a3/0x3b4
(XEN) [   84.888094]    [<ffff82d04026ef3b>] S qinval.c#flush_iotlb_qi+0x12b/0x385
(XEN) [   84.894894]    [<ffff82d04026bbdd>] S iommu.c#iommu_flush_iotlb+0xcd/0x1f9
(XEN) [   84.901859]    [<ffff82d0402795d6>] S iommu_iotlb_flush+0x46/0xbf
(XEN) [   84.908037]    [<ffff82d040279cfa>] S iommu_legacy_map+0x6a/0x7b
...
(XEN) [   84.933120]    [<ffff82d040232d98>] S do_memory_op+0x2618/0x2fa1

Run 1/3: XL016-V01601-STATS: total=79368 in_irq=29200 nested=16 sync_done=79367 async_pend=0 premature=0 spin_iters=0
Run 2/3: XL016-V01601-STATS: total=158148 in_irq=57975 nested=29 sync_done=158147 async_pend=0 premature=0 spin_iters=0
Run 3/3: XL016-V01601-STATS: total=238800 in_irq=88622 nested=56 sync_done=238800 async_pend=0 premature=0 spin_iters=0
```

### Normal-use check
- Stock `test-pv64-example` (`SUCCESS`) and `test-hvm64-example` (`SUCCESS`) both passed on the same diagnostic `vtd-r44` boot, and all three 25,000-cycle `test-pv64-xl016-qi-iotlb` runs exited `SUCCESS`.

### Evidence tier and caveats
- Live nested KVM Intel VT-d execution with read-only diagnostic instrumentation on `xen44` (`4.22.0`).
- **Directly proven live (3/3 runs, 56 hits):** hard-IRQ reentrancy (`depth=2`) into `queue_invalidate_wait()` right at outer `_spin_unlock_irqrestore()` via `do_IRQ -> ack_maskable_msi_irq -> move_native_irq -> set_msi_affinity -> msi_msg_write_remap_rte -> iommu_flush_iec_index -> queue_invalidate_wait`, with both outer and inner programming the identical per-CPU `poll_slot` machine address (`0x178e2d3a0`).
- **Kit limit stated plainly:** QEMU 8.2.2's emulated `intel-iommu` executes QI descriptors synchronously inside the `DMAR_IQT_REG` write handler (`sync_done=239003`, `async_pend=0`, `spin_iters=0`, `iqh == iqt`, `premature=0`), so premature wait-loop exit while `DMAR_IQH_REG` lags behind an in-flight wait descriptor cannot trigger on QEMU's synchronous VT-d model and would require a dedicated bare-metal Intel VT-d host where an instrumented hypervisor can be booted.

---

LAB V-016-02: reproduced

### Where it ran
- Nested KVM Intel VT-d VM on `aws` (`vtd-r44` unmodified stock `xen44` release, `vtd-r43` unmodified stock `xen43` release, and `vtd-r44` read-only diagnostic `xen44` release for exact call-site attribution) with emulated Intel `e1000e` (`0000:00:04.0`, MSI-X cap at `0xa0`, 5 vectors, BAR3 `0xfeb50000`) passed through to a 2-vCPU HVM64 XTF guest (`scripts/xl016-msix-race/`).

### Versions and Xen command line (from `serial.log`)
- Unmodified stock `xen44` release (`vtd-r44`, `logs/v-016-02-vtd-r44-stock-serial.log`):
  - `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026`
  - `build-id: 4d65352013e26a85327393fa0e6cd257e0600d1b`
  - `Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force,verbose`
  - Fresh-boot `dom0_boot_id`s where leak reproduced: `716923da-fd9c-40cf-8782-4d5383019fb7` (300 iters), `931bf521-ed49-4aa5-b231-108e2268c053` (1500 iters), `ec1e3866-413b-4c94-b7bb-35b36244a213` (1500 iters), `25427957-c07b-4607-b290-3c404a8d97c1` (3000 iters); one 1500-iter boot (`758b2742-37ac-4756-b163-b46b08c4dbff`) missed the race window (`0004`).
- Unmodified stock `xen43` release (`vtd-r43`, `logs/v-016-02-vtd-r43-serial.log`):
  - `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026`
  - `build-id: 2b40b081744b307f192b91d250575de2a446fa9b`
  - `Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force,verbose`
  - `dom0_boot_id`: `1f91c75a-b143-4a91-b138-7f253db03630` (3000 iters).
- Diagnostic attribution `xen44` release (`vtd-r44`, `build-id: 00cb3a271b9dbf6b2fbff5f5b8cce12cfd2a38fd`, `dom0_boot_id`: `a127cdbc-187a-4e43-90b9-485d22867df0`).

### KSM state
- `aws` host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, dom0 `/sys/kernel/mm/ksm/run = 0` on all boots.

### Commands (to reproduce or test a fix)
```bash
# On aws (unmodified stock xen44 or xen43):
/srv/e2e/XL-016/vm.sh start vtd-r44 vtd xen44 release 22510 "iommu=force,verbose"
/srv/e2e/XL-016/vm.sh copy vtd-r44 R/XL-016/scripts/xl016-msix-race /opt/xtf/tests/xl016-msix-race
/srv/e2e/XL-016/vm.sh copy vtd-r44 R/XL-016/scripts/xl016-msix-ctrl /opt/xtf/tests/xl016-msix-ctrl
/srv/e2e/XL-016/vm.sh ssh vtd-r44 "make -C /opt/xtf -j4 TESTS='tests/xl016-msix-race tests/xl016-msix-ctrl'" < /dev/null

# Inside dom0:
modprobe xen-pciback
xl pci-assignable-add 0000:00:04.0
setpci -s 00:04.0 a2.w=0004 && setpci -s 00:04.0 a2.w           # baseline: 0004
cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm64-xl016-msix-ctrl
setpci -s 00:04.0 a2.w=0004 && setpci -s 00:04.0 a2.w           # control: 0004
./xtf-runner --results-mode=logfile test-hvm64-xl016-msix-race  # 3000 iters
setpci -s 00:04.0 a2.w=0004 && setpci -s 00:04.0 a2.w           # pre-fix: 4004; post-fix: 0004
xl create -F /tmp/reassign-check.cfg                            # pre-fix: RC=3 (-EBUSY); post-fix: RC=0
```

### Decisive lines verbatim
Normal-use control and stock `xen44` fresh-boot race runs (`logs/v-016-02-stock-xen44-3x.log`, `logs/v-016-02-stock-xen44-run4.log`, `logs/v-016-02-vtd-r44-stock-serial.log`):
```
BASELINE readback=0004
--- Normal-use control (sequential MSI-X enable/mask/disable, no race) ---
[2026-12-21 14:01:41] Completed 50 sequential MSI-X enable/mask/disable iterations
test-hvm64-xl016-msix-ctrl               SUCCESS
AFTER_CONTROL readback=0004
AFTER_CONTROL_REASSIGN_RC=0
[2026-12-21 14:01:51] Test result: SUCCESS

--- Stock xen44 Race Run 1 (boot 931bf521, 1500 iters) ---
BASELINE readback=0004
[2026-12-21 14:02:35] Completed 1500 MSI-X disable/mask race iterations
AFTER_RACE readback=4004
libxl: error: libxl_pci.c:1449:pci_add_dm_done: Domain 4:xc_assign_device failed: Device or resource busy
AFTER_RACE_REASSIGN_RC=3

--- Stock xen44 Race Run 2 (boot ec1e3866, 1500 iters) ---
BASELINE readback=0004
[2026-12-21 14:03:45] Completed 1500 MSI-X disable/mask race iterations
AFTER_RACE readback=4004
libxl: error: libxl_pci.c:1449:pci_add_dm_done: Domain 2:xc_assign_device failed: Device or resource busy
AFTER_RACE_REASSIGN_RC=3

--- Stock xen44 Race Run 4 (boot 25427957, 3000 iters) ---
BASELINE readback=0004
[2026-12-21 14:16:54] Completed 3000 MSI-X disable/mask race iterations
AFTER_RACE readback=4004
libxl: error: libxl_pci.c:1449:pci_add_dm_done: Domain 2:xc_assign_device failed: Device or resource busy
AFTER_RACE_REASSIGN_RC=3
(XEN) [   96.958840] d2: assign (0000:00:04.0) failed (-16)
```

Stock `xen43` cross-check (`logs/v-016-02-stock-xen43.log`, `logs/v-016-02-vtd-r43-serial.log`):
```
BASELINE readback=0004
AFTER_CONTROL readback=0004
[2026-12-21 14:20:57] Completed 3000 MSI-X disable/mask race iterations
AFTER_RACE readback=4004
libxl: error: libxl_pci.c:1544:pci_add_dm_done: Domain 3:xc_assign_device failed: Device or resource busy
AFTER_RACE_REASSIGN_RC=3
(XEN) [  115.975071] d3: assign (0000:00:04.0) failed (-16)
```

Read-only diagnostic attribution on `xen44` (`logs/v-016-01-trace-and-v-016-02-attr.log`), isolating `V-016-02` (`__pci_disable_msix`) from `X44-0147-04` (`msi_set_mask_bit` vs `msi_set_mask_bit`):
```
BEFORE_ATTR readback=0004
AFTER_ATTR readback=4004
(XEN) [  273.970949] XL016-V01602: __pci_disable_msix wrote leaked host_maskall=1 on 0000:00:04.0 irq=35 ctrl=0x4004
```

### Normal-use check
- Sequential MSI-X enable/mask/disable (`test-hvm64-xl016-msix-ctrl`, 50 iterations) on the same 2-vCPU HVM64 passthrough setup kept `a2.w = 0004` on both `xen44` and `xen43`, and immediate reassignment of `0000:00:04.0` to a fresh HVM64 guest (`xl016-reassign-check`) succeeded (`RC=0`, `Test result: SUCCESS`).

### Evidence tier
- Live pre-fix execution on unmodified stock `xen44` (`4.22.0`) and `xen43` (`4.19.6`) release hypervisors under nested KVM Intel VT-d with an emulated `e1000e` PCIe device passed through to an unprivileged 2-vCPU HVM64 guest, plus read-only diagnostic call-site attribution on `xen44` confirming `__pci_disable_msix()` as the first function to leak `host_maskall=1`.
