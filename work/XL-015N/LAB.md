# XL-015N lab results: X44-0146-01, X44-0153-01, X44-0154-01

Summary of outcomes:
- `X44-0146-01` (`xen/arch/x86/irq.c:3003`, `allocate_and_map_gsi_pirq()` / `allocate_pirq()` / `map_domain_pirq()` accepting `pirq == 0` while `domain_irq_to_pirq()` uses `0` as its unmapped sentinel): **blocked safety-policy** on generating or running an active guest-to-host NULL-pointer-write Xen crash trigger (`pirq = 0` dual-mapping + unmap/teardown crash). Confirmed every source, compiled-binary (`xen-syms-4.22.0~debug`), and bare-metal PCI GSI precondition (`amd1bm` assignable NIC/USB GSIs `30, 34, 41, 42, 46`; `perf2bm`/`perf3bm` NIC GSIs `16, 17`), and verified the live `XSM_DM_PRIV` PV64-stubdom -> HVM64-target `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` lifecycle (`pirq = -1 -> auto_pirq = 16`, `-EPERM` vs dom0, `-EINVAL` vs OOB pirq) **3/3** across all four `xenlab` builds (`xen44` debug/release and `xen43` debug/release).
- `X44-0153-01` (`xen/drivers/passthrough/amd/iommu_cmd.c:60`, `flush_command_buffer()` per-CPU `poll_slot` hard-IRQ reentrancy): **reproduced (reentrancy and shared `poll_slot` path, 3/3 runs; hardware `CMD_HEAD` lag not observable on QEMU synchronous `amd-iommu`)** on `xen44` release with zero-MMIO-overhead read-only diagnostic instrumentation (QEMU 8.2.2 emulated AMD EPYC + `-device amd-iommu,intremap=on`, `iommu=force`). Concurrent PV64 RW-map/unmap IOTLB flushes on pCPU 1 and `virtio-blk` MSI-X affinity migrations produced **12 live `depth=2` hard-IRQ reentries across 3/3 80,000-iter trials (+4, +6, +2)** sharing the identical `per_cpu__poll_slot` machine address (`saddr=0x178e213a8 == outer_saddr=0x178e213a8`), with verbatim Xen call traces proving `do_IRQ -> ack_maskable_msi_irq -> move_native_irq -> move_masked_irq -> set_msi_affinity -> write_msi_msg -> amd_iommu_msi_msg_update_ire -> flush_command_buffer` preempting outer `flush_command_buffer` right at `_spin_unlock_irqrestore+0x30/0x35` (`flush_command_buffer+0x27f`, the exact return address of `call send_iommu_command`).
- `X44-0154-01` (`xen/drivers/passthrough/amd/iommu_init.c:558`, `parse_event_log_entry()` un-ratelimited `XENLOG_ERR` logging and `O(ivrs_bdf_entries)` BDF scan in `do_amd_iommu_irq()` softirq tasklet): **blocked hardware** (and active softirq-livelock DoS storm bounded by safety policy). QEMU 8.2.2's emulated `amd-iommu` cannot deliver any `IO_PAGE_FAULT` events because `amdvi_test_mask()` uses bitwise `|` instead of `&` (`amdvi_log_event()` always returns early on its first line; verified live with `amdvi_translation_result gpa 0xf000000 hpa 0x0` leaving `EVT_TAIL = 0x0`). Confirmed compiled-binary `<0>AMD-Vi: ...` (`XENLOG_ERR`) vs `<G><1>[VT-D]DMAR: ...` (`XENLOG_G_WARNING`) and the unpreempted `0 .. ivrs_bdf_entries - 1` loop in both `xen-syms-4.22.0~debug` and bare-metal `amd1bm` shipped `/boot/xen-4.19.6.gz`, verified `ivrs_bdf_entries = 65536` (`IVHD max_bdf = 0xffff`) on bare-metal AMD Zen 5 `amd1bm` (read-only), and verified the Intel VT-d `XENLOG_G_WARNING` rate-limiting control live on unmodified stock `xen44` release (`vtd-r44`: 15 unmapped EDU DMA writes / 30 `printk` calls capped to 10 lines under `guest_loglvl=none/warning`).

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6527P, `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, KSM `/sys/kernel/mm/ksm/run = 0`, QEMU `8.2.2` (`1:8.2.2+ds-0ubuntu1.20`) |
| Base images used (read-only) | `/srv/qubes-lab/xenlab/images/xen44.qcow2` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches) and `xen43.qcow2` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), Debian 13.8 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`, `mem-merge=off`, dom0 KSM `0`. (`rpm -q xen-hypervisor` is N/A on Debian kit dom0.) |
| Bare-metal Qubes OS 4.3.2 hosts checked (read-only) | `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`, AMD Ryzen 7 9700X Zen 5, 8 CPUs, 65142 MiB, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id` `893686539984cf2275dd415f89754cb2c87dede0`, AMD-Vi, `ivrs_bdf_entries = 65536`, KSM `0`); `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, Intel, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`); `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, Intel, `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`). Zero bare-metal locks taken, zero packages/configs modified. |
| Kit differences vs Qubes OS | (1) Default `xenlab` VMs (`XL-015N-r44`, `XL-015N-r43`) run nested KVM without an IOMMU; IOMMU runs (`amd-r44`, `amd-r44-v2`, `vtd-r44`) used overlays backed by `xen44.qcow2` via `scripts/vm_iommu.sh` with `-device amd-iommu,intremap=on` under QEMU TCG (`-accel tcg,tb-size=512,thread=multi -cpu EPYC,-monitor,-smap`, emulated CPU/IOMMU, not real AMD silicon) or `-device intel-iommu,intremap=on,caching-mode=on,snoop-control=on` under KVM. (2) dom0 is Debian + `xl` rather than Qubes dom0 + `libvirt`/`qubesd` + PV64 Linux stubdom (for `X44-0146-01`, the exact `xc_domain_set_target` + `xc_physdev_map_pirq` + `xc_domain_irq_permission` `XSM_DM_PRIV` stubdom-target setup was recreated directly in `libxenctrl` with a PV64 XTF stub domain targeting an HVM64 domain). (3) Compiler is Debian GCC 14.2.0 instead of Fedora GCC 14.3.1. |
| Cleanup | All `xenlab` VMs (`XL-015N-r44`, `XL-015N-r43`) stopped with overlays deleted; all custom IOMMU VMs (`amd-r44`, `amd-r44-v2`, `vtd-r44`) stopped and `/srv/e2e/XL-015N` removed (`ps -ef` shows zero `xl015n` processes; `/srv/e2e/XL-015N` absent). |

---

LAB X44-0146-01: blocked safety-policy (active guest-to-host NULL-pointer-write Xen crash trigger via pirq=0 dual-mapping and unmap/teardown declined; all r44/r43 source, compiled xen-syms disassembly, bare-metal PCI GSI preconditions, and 3/3 live benign PV64-stubdom -> HVM64-target XSM_DM_PRIV GSI map/unmap checks verified on xen44 and xen43 debug and release builds)

### Where it ran
- `xenlab` on `aws`: `XL-015N-r44` (`xen44` debug and release) and `XL-015N-r43` (`xen43` debug and release), with benign PV64 stub domain (`scripts/xl015n-pirq-norm`) paired via `xc_domain_set_target()` (`scripts/stub_grant.c`) to a paused HVM64 target domain (`test-hvm64-example`) using unused IO-APIC GSI 11.
- Read-only bare-metal PCI GSI check on Qubes OS 4.3.2 (`amd1bm`, `perf2bm`, `perf3bm`).

### Versions and Xen command line
- `XL-015N-r44` (`xen44` debug): `xen_version : 4.22.0`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `dom0_boot_id=737ae985-5f87-432d-85df-7621cfb0857a`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
- `XL-015N-r44` (`xen44` release): `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `dom0_boot_id=af309366-6315-4834-8641-3ef04435c402`.
- `XL-015N-r43` (`xen43` debug): `xen_version : 4.19.6`, `build_id : 5ad638fc94337b900b63772a1e8d43bb559474b1`, `dom0_boot_id=dff51de2-4e1a-449f-981e-4cb956402e6a`.
- `XL-015N-r43` (`xen43` release): `xen_version : 4.19.6`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `dom0_boot_id=cd138605-25a7-4cf4-9a8e-201840a3f129`.
- Xen command line on all four boots: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`.
- `rpm -q xen-hypervisor`: N/A on Debian kit dom0; bare-metal Qubes OS 4.3.2 `amd1bm` / `perf2bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64`.

### KSM state
- `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, all four kit dom0 boots `/sys/kernel/mm/ksm/run = 0`, bare-metal `amd1bm`/`perf2bm`/`perf3bm` `/sys/kernel/mm/ksm/run = 0`.

### Commands
```bash
# On aws (runs benign 3x PV64-stubdom -> HVM64-target GSI map/unmap lifecycle + stock XTF baselines
# on xen44 debug/release and xen43 debug/release; scripts in R/XL-015N/scripts/):
R=/srv/qubes-lab/runs/completion-20261212/XL-015N
xenlab start XL-015N-r44 xen44 debug
bash "$R/scripts/run_benign_pirq_suite.sh" XL-015N-r44 11
xenlab stop XL-015N-r44

xenlab start XL-015N-r43 xen43 debug
bash "$R/scripts/run_benign_pirq_suite.sh" XL-015N-r43 11
xenlab stop XL-015N-r43
```

### Decisive lines verbatim
1. Compiled binary preconditions in unmodified `/usr/lib/debug/xen-syms-4.22.0~debug` (`logs/xen44-disasm-check.log`):
```
# allocate_pirq(): checks pirq < 0 (js), accepts pirq == 0, treats current_pirq == 0 as unmapped
ffff82d0403197dc:	85 db                	test   %ebx,%ebx
ffff82d0403197de:	78 3e                	js     ffff82d04031981e <allocate_pirq+0x9a>
ffff82d0403197e0:	45 85 e4             	test   %r12d,%r12d
ffff82d0403197e3:	0f 84 9a 00 00 00    	je     ffff82d040319883 <allocate_pirq+0xff>

# map_domain_pirq(): checks pirq < 0 (js, accepting pirq == 0) vs irq <= 0 (jle, rejecting irq == 0)
ffff82d0403199e1:	45 85 ff             	test   %r15d,%r15d
ffff82d0403199e4:	0f 88 44 01 00 00    	js     ffff82d040319b2e <map_domain_pirq+0x1ba>
ffff82d0403199ea:	45 3b bd 28 01 00 00 	cmp    0x128(%r13),%r15d
ffff82d0403199f1:	0f 83 37 01 00 00    	jae    ffff82d040319b2e <map_domain_pirq+0x1ba>
ffff82d0403199f7:	45 85 f6             	test   %r14d,%r14d
ffff82d0403199fa:	0f 8e 2e 01 00 00    	jle    ffff82d040319b2e <map_domain_pirq+0x1ba>

# unmap_domain_pirq() -> inlined clear_domain_irq_pirq(): unconditional write through radix_tree_lookup_slot() return value
ffff82d04031a342:	e8 4d 1a f1 ff       	call   ffff82d04022bd94 <radix_tree_lookup_slot>
ffff82d04031a347:	48 c7 00 02 00 00 00 	movq   $0x2,(%rax)
```
2. Live benign PV64-stubdom -> HVM64-target `XSM_DM_PRIV` GSI map/unmap lifecycle across all 4 builds (`logs/x44-0146-01-xen44-benign.log`, `logs/x44-0146-01-xen43-benign.log`):
```
# xen44 debug (3/3):
STUB_SETUP stub=12 target=11 gsi=11 stub_pirq=11 map_rc=0 perm_rc=0 target_rc=0
[2026-12-22 12:34:26] BENIGN_STUBDOM_GSI_OK target=11 gsi=11 auto_pirq=16 dom0_eperm=-1 oob_einval=-22 unmap_rc=0
[2026-12-22 12:34:26] Test result: SUCCESS
STUB_SETUP stub=14 target=13 gsi=11 stub_pirq=11 map_rc=0 perm_rc=0 target_rc=0
[2026-12-22 12:34:26] BENIGN_STUBDOM_GSI_OK target=13 gsi=11 auto_pirq=16 dom0_eperm=-1 oob_einval=-22 unmap_rc=0
[2026-12-22 12:34:26] Test result: SUCCESS
STUB_SETUP stub=16 target=15 gsi=11 stub_pirq=11 map_rc=0 perm_rc=0 target_rc=0
[2026-12-22 12:34:27] BENIGN_STUBDOM_GSI_OK target=15 gsi=11 auto_pirq=16 dom0_eperm=-1 oob_einval=-22 unmap_rc=0
[2026-12-22 12:34:27] Test result: SUCCESS

# xen44 release (3/3):
STUB_SETUP stub=4 target=3 gsi=11 stub_pirq=11 map_rc=0 perm_rc=0 target_rc=0
[2026-12-22 12:34:43] BENIGN_STUBDOM_GSI_OK target=3 gsi=11 auto_pirq=16 dom0_eperm=-1 oob_einval=-22 unmap_rc=0
[2026-12-22 12:34:43] Test result: SUCCESS

# xen43 debug & release (3/3 each):
STUB_SETUP stub=4 target=3 gsi=11 stub_pirq=11 map_rc=0 perm_rc=0 target_rc=0
[2026-12-22 12:35:01] BENIGN_STUBDOM_GSI_OK target=3 gsi=11 auto_pirq=16 dom0_eperm=-1 oob_einval=-22 unmap_rc=0
[2026-12-22 12:35:01] Test result: SUCCESS
STUB_SETUP stub=4 target=3 gsi=11 stub_pirq=11 map_rc=0 perm_rc=0 target_rc=0
[2026-12-22 12:35:18] BENIGN_STUBDOM_GSI_OK target=3 gsi=11 auto_pirq=16 dom0_eperm=-1 oob_einval=-22 unmap_rc=0
[2026-12-22 12:35:18] Test result: SUCCESS
```
3. Bare-metal Qubes OS 4.3.2 non-zero sysfs PCI GSI precondition (`logs/baremetal-readonly-check.log`):
```
# amd1bm (all 5 assignable NIC/USB controllers have 0 < irq < PCI_IRQ_LINE_LIMIT):
  0000:06:00.0 vendor=0x8086 device=0x1533 class=0x020000 irq=34
  0000:07:00.0 vendor=0x8086 device=0x1533 class=0x020000 irq=30
  0000:08:00.3 vendor=0x1022 device=0x15b6 class=0x0c0330 irq=41
  0000:08:00.4 vendor=0x1022 device=0x15b7 class=0x0c0330 irq=42
  0000:09:00.0 vendor=0x1022 device=0x15b8 class=0x0c0330 irq=46
# perf2bm / perf3bm (NICs):
  0000:03:00.0 vendor=0x8086 device=0x1563 class=0x020000 irq=16
  0000:03:00.1 vendor=0x8086 device=0x1563 class=0x020000 irq=17
```

### Normal-use check
- Stock `test-pv64-example` (`SUCCESS`) and `test-hvm64-example` (`SUCCESS`) passed on all 4 builds (`xen44` debug/release, `xen43` debug/release), and the paired HVM64 target domain unpaused and completed `Hello World` / `Test result: SUCCESS` after every stubdom GSI map/unmap cycle (12/12 runs).

### Evidence tier
- Source inspection (`r44` `xen/arch/x86/irq.c:1314-1357, 2183-2216, 2381-2529, 2924-3015`; `r43` identical at `:2902-2995`), compiled `xen-syms-4.22.0~debug` disassembly, read-only bare-metal Qubes OS 4.3.2 PCI GSI inspection, and live `xenlab` execution of the benign `XSM_DM_PRIV` stubdom-target `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` path (`pirq = -1` auto-allocation and bounds checks only). No `pirq = 0` crash trigger was generated or executed.

---

LAB X44-0153-01: reproduced

### Where it ran
- Emulated AMD-Vi VM on `aws` (`amd-r44-v2`, `scripts/vm_iommu.sh`, QEMU 8.2.2 `-machine q35,kernel-irqchip=split,mem-merge=off -accel tcg,tb-size=512,thread=multi -cpu EPYC,-monitor,-smap -smp 4 -m 4096 -mem-prealloc -device amd-iommu,intremap=on -device edu,bus=pcie.0,addr=0x4 -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x5 -no-shutdown`). **Emulated AMD EPYC CPU and emulated AMD-Vi under QEMU TCG, not real AMD hardware.**
- `xen44` release hypervisor built with zero-MMIO-overhead read-only diagnostic counters and `WARN()` in `xen/drivers/passthrough/amd/iommu_cmd.c` (`scripts/apply_diag_amd.py`, zero changes to Xen's locking, IRQ state, or command-buffer logic; `xl015n_fc_depth` brackets strictly `[line 75 .. line 93]` with zero MMIO reads added inside the bracket).
- Source equivalence verified on `r43` (`xen/drivers/passthrough/amd/iommu_cmd.c:57-101` has identical `poll_slot` code, differing only in `&PCI_SBDF(iommu->seg, iommu->bdf)` vs `&iommu->sbdf` in `printk`) and read-only AMD-Vi/MSI-X verification on bare-metal `amd1bm` (`xen-hypervisor-4.19.6-9.fc41.x86_64`).

### Versions and Xen command line
- Zero-MMIO diagnostic `xen44` release (`amd-r44-v2`, `logs/x44-0153-01-amd-r44-v2-3x.log`, `logs/x44-0153-01-amd-r44-v2-serial.log`):
  - `xen_version : 4.22.0`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `cc_compile_date : Tue Dec 22 13:01:30 UTC 2026`, `build_id : 3236e4eb7d8a19c0bf751d1313eeaf51b4ac77ed`
  - `xen_commandline : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force loglvl=info guest_loglvl=none/warning smap=0`
  - `AMD-Vi: IOMMU 0 Enabled.`, `Interrupt remapping enabled`, `virt_caps : pv hvm hvm_directio pv_directio hap gnttab-v1`
  - `dom0_boot_id=1100855a-3fe5-4f49-bdc3-5625cc5a9ed9`
- `rpm -q xen-hypervisor`: N/A on Debian kit dom0.

### KSM state
- `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, `amd-r44-v2` dom0 `/sys/kernel/mm/ksm/run = 0`.

### Commands (to reproduce or test a fix)
```bash
# On aws (requires scripts/vm_iommu.sh, scripts/apply_diag_amd.py, scripts/xl015n-amd-flush/,
# and scripts/run_amd_v2_full.sh from R/XL-015N/scripts/):
R=/srv/qubes-lab/runs/completion-20261212/XL-015N
sudo mkdir -p /srv/e2e/XL-015N && sudo chown ubuntu:ubuntu /srv/e2e/XL-015N
cp "$R/scripts/vm_iommu.sh" /srv/e2e/XL-015N/vm_iommu.sh
bash "$R/scripts/run_amd_v2_full.sh"

# To test a candidate fix on r44 (or r43 by changing xen44 -> xen43 and /usr/src/xen-4.19.6):
# apply the fix patch alongside scripts/apply_diag_amd.py before building xen.gz and rebooting.
# Fix criterion: either nested=0 (IRQs kept disabled across poll_slot init/submit/wait or
# non-reentrant), or distinct per-invocation / monotonic completion tokens so inner and outer
# calls on the same pCPU can never satisfy or clobber each other's binary 0/1 poll_slot.
```

### Decisive lines verbatim
From `logs/x44-0153-01-amd-r44-v2-3x.log`:
```
=== BASELINE BEFORE NORMAL-USE ===
(XEN) [   48.354286] XL015N-0153-STATS: total=135 in_irq=22 nested=0 phase1=0 phase2=0 pre_send_done=0 sync_done=135 async_pend=0 spin_iters=0 ivrs_bdf_entries=256
=== NORMAL-USE CHECK 2: 2000-iter flush loop WITHOUT IRQ affinity migration ===
[2026-12-22 13:04:28] AMD_FLUSH_LOOP_OK iters=2000
[2026-12-22 13:04:28] Test result: SUCCESS
(XEN) [   50.847004] XL015N-0153-STATS: total=2185 in_irq=31 nested=0 phase1=0 phase2=0 pre_send_done=0 sync_done=2185 async_pend=0 spin_iters=0 ivrs_bdf_entries=256

--- STATS AFTER TRIAL 1/3 (80000 iters on pCPU 1 + concurrent virtio1-req MSI-X affinity toggle CPU 1<->2) ---
[2026-12-22 13:04:44] AMD_FLUSH_LOOP_OK iters=80000
[2026-12-22 13:04:44] Test result: SUCCESS
(XEN) [   66.121492] XL015N-0153-STATS: total=89562 in_irq=7367 nested=4 phase1=4 phase2=0 pre_send_done=0 sync_done=89562 async_pend=0 spin_iters=0 ivrs_bdf_entries=256

--- STATS AFTER TRIAL 2/3 ---
[2026-12-22 13:04:59] AMD_FLUSH_LOOP_OK iters=80000
[2026-12-22 13:04:59] Test result: SUCCESS
(XEN) [   81.016809] XL015N-0153-STATS: total=176755 in_irq=14519 nested=10 phase1=10 phase2=0 pre_send_done=0 sync_done=176755 async_pend=0 spin_iters=0 ivrs_bdf_entries=256

--- STATS AFTER TRIAL 3/3 ---
[2026-12-22 13:05:14] AMD_FLUSH_LOOP_OK iters=80000
[2026-12-22 13:05:14] Test result: SUCCESS
(XEN) [   96.183525] XL015N-0153-STATS: total=263754 in_irq=21477 nested=12 phase1=12 phase2=0 pre_send_done=0 sync_done=263754 async_pend=0 spin_iters=0 ivrs_bdf_entries=256

(XEN) [   57.350638] XL015N-0153-NESTED: hit=1 cpu=1 depth=2 phase=1 in_irq=1 irqs_on=0 outer_irq_en=1 saddr=0x178e213a8 outer_saddr=0x178e213a8 pre_slot=1 outer_tail=0xcd0 sw_tail=0xcf0
(XEN) [   57.351599] Xen WARN at ...-4.22.0/xen/drivers/passthrough/amd/iommu_cmd.c:149
(XEN) [   57.360735] Xen call trace:
(XEN) [   57.360827]    [<ffff82d040209ce6>] R iommu_cmd.c#flush_command_buffer.cold+0xdc/0x123
(XEN) [   57.361067]    [<ffff82d040275bec>] S amd_iommu_msi_msg_update_ire+0x3cc/0x61c
(XEN) [   57.361214]    [<ffff82d04030b85b>] S msi.c#write_msi_msg+0x3b/0x17b
(XEN) [   57.361330]    [<ffff82d04030ba0a>] S set_msi_affinity+0x6a/0x77
(XEN) [   57.361454]    [<ffff82d04030f5a5>] S move_masked_irq+0x55/0x7c
(XEN) [   57.361586]    [<ffff82d04030f602>] S move_native_irq+0x32/0x47
(XEN) [   57.361940]    [<ffff82d04030aac5>] S msi.c#ack_maskable_msi_irq+0x15/0x49
(XEN) [   57.362264]    [<ffff82d040310af6>] S do_IRQ+0xa6/0x52f
(XEN) [   57.362507]    [<ffff82d040201a65>] S common_interrupt+0x135/0x142
(XEN) [   57.362677]    [<ffff82d04023ba30>] S _spin_unlock_irqrestore+0x30/0x35
(XEN) [   57.362976]    [<ffff82d0402764af>] S iommu_cmd.c#flush_command_buffer+0x27f/0x357
(XEN) [   57.363369]    [<ffff82d0402767f7>] S iommu_cmd.c#_amd_iommu_flush_pages+0xd7/0x17e
(XEN) [   57.363664]    [<ffff82d040273634>] S amd_iommu_flush_iotlb_pages+0x54/0x8c
(XEN) [   57.363921]    [<ffff82d0402795d6>] S iommu_iotlb_flush+0x46/0xbf
(XEN) [   57.364081]    [<ffff82d0402799fa>] S iommu_legacy_unmap+0x6a/0x7b
(XEN) [   57.365177]    [<ffff82d040232055>] S do_memory_op+0x1915/0x2fa1

# Disassembly confirming ffff82d0402764af is the exact return address of call send_iommu_command
# (which tail-calls _spin_unlock_irqrestore at 0xffff82d040276223):
ffff82d0402764aa:	e8 c1 fc ff ff       	call   ffff82d040276170 <send_iommu_command>
ffff82d0402764af:	48 89 e2             	mov    %rsp,%rdx
```

### Normal-use check
- Stock `test-pv64-example` (`SUCCESS`) passed on the same diagnostic `amd-r44-v2` boot, a 2,000-iter `test-pv64-xl015n-amd-flush` run without concurrent IRQ affinity migration passed (`AMD_FLUSH_LOOP_OK iters=2000`, `total: 135 -> 2185`, `nested=0`), and all three 80,000-iter runs exited `SUCCESS`. (Note: HVM guests cannot run under QEMU TCG `-cpu EPYC` without nested NPT/SVM because Qubes disables shadow paging.)

### Evidence tier and caveats
- Live execution of `xen44` (`4.22.0`) release with zero-MMIO-overhead read-only diagnostic instrumentation under QEMU TCG emulated AMD EPYC + emulated `amd-iommu` (`intremap=on`).
- **Directly proven live (3/3 runs, 12 hits):** hard-IRQ reentrancy (`depth=2`) into `flush_command_buffer()` strictly at `_spin_unlock_irqrestore` on exit from `send_iommu_command()` via `do_IRQ -> ack_maskable_msi_irq -> move_native_irq -> move_masked_irq -> set_msi_affinity -> write_msi_msg -> amd_iommu_msi_msg_update_ire -> flush_command_buffer`, with both outer and inner calls programming and polling the identical per-CPU `poll_slot` machine address (`0x178e213a8`).
- **Kit limit stated plainly:** QEMU 8.2.2's emulated `amd-iommu` executes `amdvi_cmdbuf_run()` synchronously inside the `IOMMU_CMD_BUFFER_TAIL_OFFSET` write handler (`sync_done=263754`, `async_pend=0`, `spin_iters=0`), so observing hardware `IOMMU_CMD_BUFFER_HEAD_OFFSET` lagging behind an in-flight `COMPLETION_WAIT` entry at wait-loop exit requires a disposable bare-metal AMD-Vi host where an instrumented hypervisor can be booted.

---

LAB X44-0154-01: blocked hardware (QEMU 8.2.2 emulated amd-iommu cannot emit IO_PAGE_FAULT events due to bitwise OR bug in amdvi_test_mask; shared bare-metal amd1bm runs r43 and cannot safely run a softirq-livelock/vCPU-starvation test or custom r44 hypervisor instrumentation; active softirq-livelock DoS trigger also bounded by safety policy)

HARDWARE-NEEDED X44-0154-01: Disposable bare-metal AMD host with an active AMD-Vi IOMMU and an assignable PCIe device (booting Xen 4.22.0 `r44` with diagnostic timing instrumentation in `do_amd_iommu_irq()`, e.g. a dedicated AMD EPYC / Ryzen metal box not shared with Qubes dom0), because (1) QEMU 8.2.2's emulated `amd-iommu` on `aws` never logs `IO_PAGE_FAULT` events due to `amdvi_test_mask()` using bitwise `|` instead of `&` (plus early `!pte` return in `amdvi_page_walk()` and missing `AMDVI_MMIO_EVENT_TAIL` / `EVT_INT` updates), and (2) `amd1bm` is a shared bare-metal Qubes OS 4.3.2 (`r43`, Xen 4.19.6) host where neither a softirq-livelock / vCPU-starvation workload nor an instrumented `r44` hypervisor swap can be safely run. (A disposable bare-metal AMD-Vi host would also allow measuring hardware `IOMMU_CMD_BUFFER_HEAD_OFFSET` lag on `X44-0153-01`.)

### Where checked
- Unmodified stock `xen44` release under emulated AMD-Vi on `aws` (`amd-r44`, `iommu=force loglvl=info guest_loglvl=none/warning smap=0`) to test `edu` unmapped DMA writes (`0x0f000000`, `0x0e000000`) and QEMU `amd-iommu` event-log behavior.
- Unmodified stock `xen44` release under nested KVM Intel VT-d on `aws` (`vtd-r44`, `iommu=force loglvl=info guest_loglvl=none/warning`) for the live VT-d `XENLOG_G_WARNING` rate-limiting control (`scripts/run_vtd_fault_control.sh`, `scripts/edu_fault_ctrl.c`).
- Read-only inspection of bare-metal AMD Zen 5 Qubes OS 4.3.2 host `amd1bm` (ACPI `IVRS` table, `xl dmesg` IRQ 56, `xen_commandline`, and shipped `/boot/xen-4.19.6.gz` binary format strings) and unmodified `/usr/lib/debug/xen-syms-4.22.0~debug` disassembly.

### Versions and Xen command line
- `vtd-r44` (unmodified stock `xen44` release, `logs/x44-0154-01-vtd-r44-control.log`):
  - `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `dom0_boot_id=359e0fa1-38b8-4bb3-8eed-e75cacf53252`
  - `xen_commandline : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force loglvl=info guest_loglvl=none/warning`
  - `xenhypfs`: `/params/loglvl = info/info`, `/params/guest_loglvl = none/warning`.
- `amd-r44` (unmodified stock `xen44` release before instrumentation): `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `dom0_boot_id=ebe6441e-86a8-43f9-8299-35dc2674c86f`.
- `amd1bm` (bare-metal Qubes OS 4.3.2, read-only): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, `sha256(/boot/xen-4.19.6.gz) = c18b4fe5c373c12bc597d1bab92a26170dd65b08c8724564aa6c980748c07524`, `boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`.

### KSM state
- `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, `vtd-r44` and `amd-r44` dom0 `/sys/kernel/mm/ksm/run = 0`, `amd1bm` `/sys/kernel/mm/ksm/run = 0`.

### Commands
```bash
# On aws (unmodified stock xen44 Intel VT-d XENLOG_G_WARNING rate-limit control):
R=/srv/qubes-lab/runs/completion-20261212/XL-015N
sudo mkdir -p /srv/e2e/XL-015N && sudo chown ubuntu:ubuntu /srv/e2e/XL-015N
cp "$R/scripts/vm_iommu.sh" /srv/e2e/XL-015N/vm_iommu.sh
bash "$R/scripts/run_vtd_fault_control.sh"

# Read-only bare-metal AMD Zen 5 check on amd1bm (IVRS table + shipped /boot/xen-4.19.6.gz strings):
zcat /boot/xen-4.19.6.gz | strings | grep -E "AMD-Vi: %s: %pp|DMAR:\[%s\] Request device" | cat -v
```

### Decisive lines verbatim
1. Compiled format-string log-level contrast in unmodified `xen-syms-4.22.0~debug` (`logs/xen44-disasm-check.log`) and shipped bare-metal Qubes OS 4.3.2 `/boot/xen-4.19.6.gz` on `amd1bm` (`logs/amd1bm-binary-strings.log`):
```
c18b4fe5c373c12bc597d1bab92a26170dd65b08c8724564aa6c980748c07524  /boot/xen-4.19.6.gz
<G><1>[VT-D]DMAR:[%s] Request device [%pp] fault addr %lx
<0>AMD-Vi: %s: %pp d%u addr %016lx flags %#x%s%s%s%s%s%s%s%s%s%s
```
2. Unpreempted `0 .. ivrs_bdf_entries - 1` BDF scan loop in unmodified `xen-syms-4.22.0~debug` `parse_event_log_entry()` (`logs/xen44-disasm-check.log`):
```
ffff82d040269def:	41 bd 00 00 00 00    	mov    $0x0,%r13d
ffff82d040269df5:	44 3b 2d 24 4e 23 00 	cmp    0x234e24(%rip),%r13d        # ffff82d04049ec20 <ivrs_bdf_entries>
ffff82d040269dfc:	73 47                	jae    ffff82d040269e45 <parse_event_log_entry+0x1fc>
ffff82d040269e06:	e8 d5 2d 00 00       	call   ffff82d04026cbe0 <get_dma_requestor_id>
ffff82d040269e0b:	44 39 e0             	cmp    %r12d,%eax
ffff82d040269e0e:	75 13                	jne    ffff82d040269e23 <parse_event_log_entry+0x1da>
ffff82d040269e1e:	e8 06 af 00 00       	call   ffff82d040274d29 <pci_check_disable_device>
ffff82d040269e23:	41 ff c5             	inc    %r13d
ffff82d040269e26:	eb cd                	jmp    ffff82d040269df5 <parse_event_log_entry+0x1ac>
```
3. Bare-metal AMD Zen 5 `amd1bm` ACPI `IVRS` table confirming worst-case `ivrs_bdf_entries = 65536` (`logs/baremetal-readonly-check.log`):
```
IVRS table: len=392 rev=2 ivinfo=0x203041
  IVHD type=0x10 len=68 iommu_devid=0x2 max_bdf=0xffff -> ivrs_bdf_entries=65536
  IVHD type=0x11 len=84 iommu_devid=0x2 max_bdf=0xffff -> ivrs_bdf_entries=65536
```
4. Live Intel VT-d control on unmodified stock `xen44` release (`logs/x44-0154-01-vtd-r44-control.log`): 15 bounded unmapped `edu` DMA writes (`0xf001000..0xf00f000`, 30 `XENLOG_G_WARNING` `printk` calls) capped to exactly 10 lines under `guest_loglvl=none/warning`:
```
(XEN) [   39.699451] [VT-D]DMAR:[DMA Write] Request device [0000:00:04.0] fault addr f001000
(XEN) [   39.706356] [VT-D]DMAR: reason 05 - PTE Write access is not set
(XEN) [   39.799341] [VT-D]DMAR:[DMA Write] Request device [0000:00:04.0] fault addr f002000
(XEN) [   39.805697] [VT-D]DMAR: reason 05 - PTE Write access is not set
(XEN) [   39.899425] [VT-D]DMAR:[DMA Write] Request device [0000:00:04.0] fault addr f003000
(XEN) [   39.905575] [VT-D]DMAR: reason 05 - PTE Write access is not set
(XEN) [   39.999373] [VT-D]DMAR:[DMA Write] Request device [0000:00:04.0] fault addr f004000
(XEN) [   40.006338] [VT-D]DMAR: reason 05 - PTE Write access is not set
(XEN) [   40.099330] [VT-D]DMAR:[DMA Write] Request device [0000:00:04.0] fault addr f005000
(XEN) [   40.106265] [VT-D]DMAR: reason 05 - PTE Write access is not set
=== COUNT OF VT-d DMAR LINES PRINTED ===
10
```
5. Emulated QEMU 8.2.2 `amd-iommu` event-log blocker observed live on `amd-r44` (`EDU` DMA writes to unmapped `0x0f000000` / `0x0e000000` blocked by translation, yet `EVT_TAIL` stayed `0x0` because QEMU `hw/i386/amd_iommu.c:145` defines `amdvi_test_mask` as `amdvi_readq(s, addr) | val`):
```
amdvi_translation_result devid: 00:04.0 gpa 0xf000000 hpa 0x0
amdvi_translation_result devid: 00:04.0 gpa 0xe000000 hpa 0x0
EVT_HEAD: 00000000fed82010: 0x0000000000000000
EVT_TAIL: 00000000fed82018: 0x0000000000000000
```

### Normal-use check
- Stock `test-pv64-example` (`SUCCESS`) and `test-hvm64-example` (`SUCCESS`) passed on `vtd-r44`, and `test-pv64-example` (`SUCCESS`) passed on `amd-r44` and `amd-r44-v2`.

### Evidence tier
- Source inspection (`r44` and `r43` `xen/drivers/passthrough/amd/iommu_init.c`, `xen/drivers/passthrough/vtd/iommu.c`, `xen/drivers/char/console.c`, `xen/drivers/passthrough/pci.c`), compiled binary strings and disassembly (`xen-syms-4.22.0~debug` and shipped `amd1bm` `/boot/xen-4.19.6.gz`), read-only bare-metal `amd1bm` ACPI `IVRS` inspection (`ivrs_bdf_entries = 65536`), live unmodified `xen44` Intel VT-d rate-limiting control (`vtd-r44`), and live diagnosis of QEMU 8.2.2's emulated `amd-iommu` event-log drop bug (`amd-r44`). Live AMD-Vi `IO_PAGE_FAULT` softirq timing and console line-rate measurement could not be executed on available hosts (see `HARDWARE-NEEDED X44-0154-01`).
