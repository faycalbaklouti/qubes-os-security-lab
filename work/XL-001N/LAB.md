# XL-001N Lab Verification - X44-0003-01, X44-0003-02

## Overview

Both leads from `R/XV-001B/VERIFY.md` (originally reported in `R/XF44-0003/FINDINGS.md`) sit in `arch_set_info_guest()` in `xen/arch/x86/domain.c` (`r44` Xen 4.22.0-1 lines `1504-1600`, `r43` Xen 4.19.6-9 lines `1409-1504`):

- `X44-0003-01` (`xen/arch/x86/domain.c:1509` in `r44`, `:1414` in `r43`): `blocked safety-policy` on generating an active PV64 hypercall-continuation self-event trigger to install a partially demoted L4 page table (`PGT_partial` set, `PGT_validated` clear) into hardware CR3 or crash Xen at `xen/arch/x86/mm.c:2814` (`BUG_ON`). All `r44`/`r43` source invariants, compiled hypervisor configs and symbol tables, Qubes OS 4.3.2 default reachability preconditions, and live `xenlab` benign 2-vCPU PV64 `VCPUOP_initialise` + `VCPUOP_up` normal-use checks were verified.
- `X44-0003-02` (`xen/arch/x86/domain.c:1543` in `r44`, `:1447` in `r43`): `reproduced` in live `xenlab` runs (`3/3` consecutive runs on `xen44` release `4.22.0`, plus `1/1` cross-check run on `xen43` release `4.19.6`). Each failed `VCPUOP_initialise` call with a valid `ctrlreg[3]` L4 table and an invalid `ctrlreg[1]` (tested across both `!cr3_page` at line `1550` and `get_page_type_preemptible` failure at line `1571`) leaves `v->arch.guest_table` populated while `v->is_initialised == 0`; each subsequent call overwrites `v->arch.guest_table` without dropping its general or `PGT_l4_page_table` type reference, permanently pinning the overwritten L4 MFNs (`caf=00000001, taf=8000000000000001`) and leaving the destroyed guest stuck forever as a dying zombie domain (`--ps-d`, `dying=2`, `nr_pages=2`). Normal-use 2-vCPU PV64 runs (`test-pv64-x44-0003-norm`) on the same boots initialized vCPU 1, ran code on vCPU 1, and tore down with zero leaked pages and zero zombie domains.

No fix code was written, no `JUDGE-QUEUE` items were created, and all `XL-001N` `xenlab` VMs (`XL-001N-r44-1`, `XL-001N-r44`, `XL-001N-r43`) were stopped with their overlay disks deleted (`logs/cleanup.log`).

## How `xenlab` differs from a Qubes OS machine (and what matters here)

- `xenlab` boots Xen nested under KVM on `aws` (`hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`) with a Debian 13.8 PV64 dom0 (`Linux 6.12.122+deb13-amd64`, `gcc 14.2.0`, `xl`/`libxl` toolstack) and no emulated IOMMU, whereas a Qubes OS machine runs Fedora 41 dom0 (`gcc 14.3.1`, `qubesd`/libvirt) and isolates HVM device models in 1-vCPU PV64 stub domains.
- Neither nested KVM execution, missing IOMMU, nor Debian dom0 affects `X44-0003-01` or `X44-0003-02`: both code paths live entirely inside Xen's own x86 PV64 hypercall implementation (`__HYPERVISOR_vcpu_op(VCPUOP_initialise, ...)` -> `common_vcpu_op()` -> `arch_initialise_vcpu()` -> `default_initialise_vcpu()` -> `arch_set_info_guest()`), which depends only on `CONFIG_PV=y` (enabled identically in `xenlab` and Qubes `xen-hypervisor` configs) and a PV64 guest with `max_vcpus >= 2`.
- What differs under Qubes OS defaults is domain configuration policy: Qubes `qubes-core-dom0-4.3.53-1.fc41` defaults AppVMs without PCI passthrough to `virt_mode="pvh"` and PCI passthrough qubes to `virt_mode="hvm"` (`qubes/vm/qubesvm.py:252-259`, `default vcpus=2` at `818-825`), while `libxl` hardcodes PV64 stub domains to `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`). Consequently, on Qubes OS only non-default `virt_mode=pv` qubes with `vcpus >= 2` (or upstream Xen multi-vCPU PV64 domUs) reach uninitialized secondary PV64 vCPUs via `VCPUOP_initialise`.

---

## Lead 1: X44-0003-01 (`xen/arch/x86/domain.c:1509` in `r44`, `:1414` in `r43`)

LAB X44-0003-01: blocked safety-policy (active PV64 hypercall-continuation self-event trigger to install a partially demoted `PGT_partial` L4 table into hardware CR3 or trigger a hypervisor `BUG_ON` crash at `xen/arch/x86/mm.c:2814` not generated due to defensive safety policy; `r44`/`r43` source invariants, compiled hypervisor configs/symbols, Qubes default reachability preconditions, and live `xenlab` benign 2-vCPU PV64 `VCPUOP_initialise` normal-use path verified)

### Where it ran
- Nested `xenlab` VMs on `aws` (`hostname=xenlab`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`):
  - `XL-001N-r44` (`xen44` release, `dom0_boot_id=f5471310-c714-40a4-8a06-b41811ebd6ac`)
  - `XL-001N-r43` (`xen43` release, `dom0_boot_id=e13db3b1-813a-4316-9a2b-52e0e798317f`)
- Static source verification on `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` on `aws2`.
- Read-only bare-metal Qubes OS 4.3.2 package/config check on `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`).

### Versions
- `XL-001N-r44` (`xen44` release): `xen_version : 4.22.0` (`RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `virt_caps : pv hvm hap gnttab-v1`, `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`, dom0 kernel `6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, `rpm -q xen-hypervisor`: N/A (installed from source in `xenlab`).
- `XL-001N-r43` (`xen43` release): `xen_version : 4.19.6` (`RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `virt_caps : pv hvm hap gnttab-v1`, `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`, dom0 kernel `6.12.122+deb13-amd64`, `rpm -q xen-hypervisor`: N/A.
- `perf2bm` (read-only bare-metal Qubes OS 4.3.2 reference): `xen-hypervisor-4.19.6-9.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `xen_version : 4.19.6`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`.

### KSM state
- `aws` lab host (`xenlab`) `/sys/kernel/mm/ksm/run`: `0` (and QEMU `mem_merge=off`).
- `XL-001N-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `XL-001N-r43` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `perf2bm` bare-metal dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
xenlab start XL-001N-r44 xen44 release
xenlab ssh XL-001N-r44 'grep -E "CONFIG_PV|CONFIG_HVM|CONFIG_SHADOW|CONFIG_DEBUG" /boot/xen-4.22.0.config /boot/xen-4.22.0~debug.config' < /dev/null
xenlab ssh XL-001N-r44 'grep -E " (arch_set_info_guest|default_initialise_vcpu|put_old_guest_table|vcpu_destroy_pagetables)$" /usr/lib/debug/xen-syms-4.22.0.map' < /dev/null
xenlab copy XL-001N-r44 /srv/qubes-lab/runs/completion-20261212/XL-001N/scripts/xtf/x44-0003-norm /opt/xtf/tests/
xenlab ssh XL-001N-r44 'make -C /opt/xtf TESTS=tests/x44-0003-norm -j4' < /dev/null
xenlab xtf XL-001N-r44 test-pv64-example
xenlab xtf XL-001N-r44 test-pv64-xsa-296
xenlab xtf XL-001N-r44 test-pv64-x44-0003-norm
xenlab ssh XL-001N-r44 'xl list; xl info | grep free_memory; xl debug-keys q; xl dmesg | tail -n 35' < /dev/null
xenlab stop XL-001N-r44
```

### Verified preconditions and decisive lines (verbatim)
1. **Source invariants verified in `r44` and `r43`**:
   - `default_initialise_vcpu()` (`xen/common/domain.c:2000-2007`) re-copies `struct vcpu_guest_context` from guest memory (`copy_from_guest(ctxt, arg, 1)`) on every `VCPUOP_initialise` hypercall continuation (`common_vcpu_op` at `xen/common/domain.c:2163-2166`).
   - `arch_set_info_guest()` (`r44` `xen/arch/x86/domain.c:1509-1513`, `r43` `xen/arch/x86/domain.c:1414-1418`) checks `else if ( cr3_page == v->arch.old_guest_table )` without checking `!v->arch.old_guest_table_partial`, clearing `v->arch.old_guest_table = NULL`, calling `put_page(cr3_page)`, assigning `v->arch.guest_table = pagetable_from_page(cr3_page)` (`1543` / `1447`), setting `v->is_initialised = 1` (`1608` / `1512`), and loading hardware CR3 via `update_cr3(v)` (`1613` / `1517`).
   - `put_old_guest_table()` (`r44` `xen/arch/x86/mm.c:3185-3195`) calls `_put_page_type(v->arch.old_guest_table, PTF_preemptible | ..., v->arch.old_guest_ptpg)` and on preemption (`-ERESTART`) sets `v->arch.old_guest_table_partial = true` while `_put_final_page_type()` (`mm.c:2778-2779`) sets `PGT_partial` (with `PGT_validated` cleared at `mm.c:2836`) and `demote_l4_table()` (`mm.c:1970-1988`) leaves upper `pl4e[i]` entries intact in the L4 page after dropping their child L3 type references.
   - `_put_page_type()` (`r44` `xen/arch/x86/mm.c:2813-2815`, `r43` `mm.c:2814-2816`) contains an unconditional release-build `BUG_ON`:
     ```c
     if ( !(flags & PTF_partial_set) )
         BUG_ON((x & PGT_partial) ||
                !((x & PGT_validated) || page_get_owner(page)->is_dying));
     ```
2. **Compiled hypervisor config and symbol table on `XL-001N-r44` (`logs/x44-0003-norm-xen44.log`) and `XL-001N-r43` (`logs/x44-0003-02-xen43.log`)**:
   ```text
   /boot/xen-4.22.0.config:CONFIG_PV=y
   /boot/xen-4.22.0.config:# CONFIG_PV32 is not set
   /boot/xen-4.22.0.config:# CONFIG_SHADOW_PAGING is not set
   /boot/xen-4.22.0.config:# CONFIG_DEBUG is not set
   0xffff82d040219fc0 T default_initialise_vcpu
   0xffff82d040302950 T arch_set_info_guest
   0xffff82d040316630 T put_old_guest_table
   0xffff82d0403166c0 T vcpu_destroy_pagetables
   ```
   ```text
   /boot/xen-4.19.6.config:CONFIG_PV=y
   /boot/xen-4.19.6.config:# CONFIG_PV32 is not set
   /boot/xen-4.19.6.config:# CONFIG_SHADOW_PAGING is not set
   /boot/xen-4.19.6.config:# CONFIG_DEBUG is not set
   0xffff82d040218640 T default_initialise_vcpu
   0xffff82d0402fe190 T arch_set_info_guest
   0xffff82d040311e90 T put_old_guest_table
   0xffff82d040311f70 T vcpu_destroy_pagetables
   ```
3. **Qubes OS 4.3.2 default reachability check (`logs/baremetal-perf2bm-readonly.log` and `r44/tools/libs/light/libxl_dm.c:2082-2085`)**:
   ```text
   xen-hypervisor-4.19.6-9.fc41.x86_64
   qubes-core-dom0-4.3.53-1.fc41.noarch
   252:def _default_virt_mode(self):
   253-    if list(self.devices["pci"].get_assigned_devices()):
   254-        return "hvm"
   255-    try:
   256-        return self.template.virt_mode
   257-    except AttributeError:
   258-        return "pvh"
   818:    vcpus = qubes.property(
   ...
   822-        default=_default_with_template("vcpus", 2),
   ```
   And `tools/libs/light/libxl_dm.c:2082-2085`:
   ```c
   libxl_domain_build_info_init_type(&dm_config->b_info, LIBXL_DOMAIN_TYPE_PV);
   dm_config->b_info.shadow_memkb = 0;
   dm_config->b_info.max_vcpus = 1;
   ```

### Normal-use check
Ran `test-pv64-example`, `test-pv64-xsa-296`, and `test-pv64-x44-0003-norm` (2-vCPU PV64 XTF domain initializing vCPU 1 with a valid read-only L4 page table, bringing vCPU 1 online with `VCPUOP_up`, confirming vCPU 1 execution, and powering off) on `XL-001N-r44` (`logs/x44-0003-norm-xen44.log`) and `XL-001N-r43` (`logs/x44-0003-02-xen43.log`):
```text
Executing 'xl create -F tests/x44-0003-norm/test-pv64-x44-0003-norm.cfg'
[2026-12-22 12:53:46] --- Xen Test Framework ---
[2026-12-22 12:53:46] Environment: PV 64bit (Long mode 4 levels)
[2026-12-22 12:53:46] PV64 VCPUOP_initialise normal-use check
[2026-12-22 12:53:46] Normal VCPUOP_initialise(1) + VCPUOP_up(1) ok: ap_ran=1
[2026-12-22 12:53:46] Success: PV64 normal VCPUOP_initialise + teardown clean
[2026-12-22 12:53:46] Test result: SUCCESS
--- post-run xl list, free_memory & debug-keys q ---
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----       9.5
free_memory            : 6059
```

### Evidence tier
Static source verification (`r44` and `r43`), compiled hypervisor `.config` and symbol-map verification, read-only Qubes OS 4.3.2 default configuration verification, and live `xenlab` benign PV64 2-vCPU `VCPUOP_initialise` normal-use verification (active crash/corruption PoC not generated or run due to safety policy).

---

## Lead 2: X44-0003-02 (`xen/arch/x86/domain.c:1543` in `r44`, `:1447` in `r43`)

LAB X44-0003-02: reproduced

### Where it ran
- Primary target tree (`r44`): nested `xenlab` VM `XL-001N-r44` (`xen44` release, `dom0_boot_id=f5471310-c714-40a4-8a06-b41811ebd6ac`) on `aws` (`hostname=xenlab`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`), 3 consecutive runs + pre/post normal-use control runs (`logs/x44-0003-02-xen44-3runs.log`, `logs/xenlab-dmesg-xen44.log`).
- Cross-check on `r43` (Qubes OS 4.3 tree): nested `xenlab` VM `XL-001N-r43` (`xen43` release, `dom0_boot_id=e13db3b1-813a-4316-9a2b-52e0e798317f`) on `aws`, normal-use control run + reproduction run (`logs/x44-0003-02-xen43.log`, `logs/xenlab-dmesg-xen43.log`).

### Versions
- `XL-001N-r44` (`xen44` release): `xen_version : 4.22.0` (`r44`, `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` patches), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `virt_caps : pv hvm hap gnttab-v1`, `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`, dom0 kernel `6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, `rpm -q xen-hypervisor`: N/A.
- `XL-001N-r43` (`xen43` release): `xen_version : 4.19.6` (`r43`, `RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` rel 9 patches), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `virt_caps : pv hvm hap gnttab-v1`, dom0 kernel `6.12.122+deb13-amd64`, `rpm -q xen-hypervisor`: N/A (matches `xen-hypervisor-4.19.6-9.fc41.x86_64` on `perf2bm`).

### KSM state
- `aws` lab host (`xenlab`) `/sys/kernel/mm/ksm/run`: `0` (and QEMU `mem_merge=off`).
- `XL-001N-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `XL-001N-r43` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands (and exact commands for another lane to test a fix)
`scripts/xtf/x44-0003-02/main.c` prepares three distinct read-only valid L4 tables (`l4_first`, `l4_second`, `l4_third`) and issues three `VCPUOP_initialise(1, &vcpu1_ctx)` calls that each validate `ctrlreg[3]` (assigning `v->arch.guest_table` at `domain.c:1543`) and then fail `ctrlreg[1]` validation with `-EINVAL`:
- Call 1: `ctrlreg[3] = l4_first`, `ctrlreg[1] = 0xffffffff` (`!cr3_page` branch at `domain.c:1550` -> `-EINVAL`).
- Call 2: `ctrlreg[3] = l4_second`, `ctrlreg[1] = writable_user_page` (`get_page_type_preemptible` `default:` branch at `domain.c:1571` -> `-EINVAL`, overwriting `l4_first` in `v->arch.guest_table`).
- Call 3: `ctrlreg[3] = l4_third`, `ctrlreg[1] = 0xffffffff` (`!cr3_page` branch -> `-EINVAL`, overwriting `l4_second` in `v->arch.guest_table`).

Commands run to observe the pre-fix defect 3 times and that a fix lane can run directly (via `scripts/run_x44_0003_checks.sh`):
```bash
RDIR=/srv/qubes-lab/runs/completion-20261212/XL-001N
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
xenlab start XL-001N-r44 xen44 release
xenlab copy XL-001N-r44 "$RDIR/scripts/xtf/x44-0003-norm" /opt/xtf/tests/
xenlab copy XL-001N-r44 "$RDIR/scripts/xtf/x44-0003-02" /opt/xtf/tests/
xenlab ssh XL-001N-r44 'make -C /opt/xtf TESTS="tests/x44-0003-norm tests/x44-0003-02" -j4' < /dev/null

# Normal-use control check (expects SUCCESS and zero dying domains in xl list):
xenlab xtf XL-001N-r44 test-pv64-x44-0003-norm
xenlab ssh XL-001N-r44 'sleep 1; xl list' < /dev/null

# 3x reproduction check (pre-fix leaves 3 dying --ps-d domains with nr_pages=2 each;
# with a fix, all 3 domains must disappear from xl list and xl debug-keys q):
for run_idx in 1 2 3; do
    xenlab xtf XL-001N-r44 test-pv64-x44-0003-02
    xenlab ssh XL-001N-r44 'sleep 1; xl list; xl debug-keys q; xl dmesg | tail -n 55' < /dev/null
done
xenlab stop XL-001N-r44
```

### Decisive lines (verbatim)
From `logs/x44-0003-02-xen44-3runs.log` on `XL-001N-r44` (`xen44` release `4.22.0`):

**Run 1 (Domain 4):**
```text
[2026-12-22 12:55:57] X44-0003-02 PV64 VCPUOP_initialise guest_table ref leak check
[2026-12-22 12:55:57] MFNs: l4_first=0x27db15 l4_second=0x27db14 l4_third=0x27db13
[2026-12-22 12:55:57] VCPUOP_initialise results: rc1=-22 rc2=-22 rc3=-22
[2026-12-22 12:55:57] Completed 3 failed VCPUOP_initialise calls; inspect dom0 xl list / debug-keys q
[2026-12-22 12:55:57] Test result: SUCCESS
...
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      11.1
(null)                                       4     0     1     --ps-d       0.0
...
(XEN) [  482.298334] General information for domain 4:
(XEN) [  482.299175]     refcnt=1 dying=2 pause_count=2
(XEN) [  482.300017]     nr_pages=2 xenheap_pages=0 dirty_cpus={} max_pages=33024
...
(XEN) [  482.305933] Memory pages belonging to domain 4:
(XEN) [  482.306802]     DomPage 000000000027db14: caf=00000001, taf=8000000000000001
(XEN) [  482.308114]     DomPage 000000000027db15: caf=00000001, taf=8000000000000001
```

**Run 2 (Domain 5):**
```text
[2026-12-22 12:55:58] MFNs: l4_first=0x27d915 l4_second=0x27d914 l4_third=0x27d913
[2026-12-22 12:55:58] VCPUOP_initialise results: rc1=-22 rc2=-22 rc3=-22
...
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      11.5
(null)                                       4     0     1     --ps-d       0.0
(null)                                       5     0     1     --ps-d       0.0
...
(XEN) [  483.882932] General information for domain 5:
(XEN) [  483.883813]     refcnt=1 dying=2 pause_count=2
(XEN) [  483.884673]     nr_pages=2 xenheap_pages=0 dirty_cpus={} max_pages=33024
...
(XEN) [  483.890568] Memory pages belonging to domain 5:
(XEN) [  483.891429]     DomPage 000000000027d914: caf=00000001, taf=8000000000000001
(XEN) [  483.892737]     DomPage 000000000027d915: caf=00000001, taf=8000000000000001
```

**Run 3 (Domain 6):**
```text
[2026-12-22 12:56:00] MFNs: l4_first=0x266715 l4_second=0x266714 l4_third=0x266713
[2026-12-22 12:56:00] VCPUOP_initialise results: rc1=-22 rc2=-22 rc3=-22
...
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      12.0
(null)                                       4     0     1     --ps-d       0.0
(null)                                       5     0     1     --ps-d       0.0
(null)                                       6     0     1     --ps-d       0.0
...
(XEN) [  485.520684] General information for domain 6:
(XEN) [  485.521470]     refcnt=1 dying=2 pause_count=2
(XEN) [  485.522271]     nr_pages=2 xenheap_pages=0 dirty_cpus={} max_pages=33024
...
(XEN) [  485.527991] Memory pages belonging to domain 6:
(XEN) [  485.528803]     DomPage 0000000000266714: caf=00000001, taf=8000000000000001
(XEN) [  485.530012]     DomPage 0000000000266715: caf=00000001, taf=8000000000000001
```

**Cross-check on `XL-001N-r43` (`xen43` release `4.19.6`, `logs/x44-0003-02-xen43.log`):**
```text
[2026-12-22 12:57:06] MFNs: l4_first=0x27db15 l4_second=0x27db14 l4_third=0x27db13
[2026-12-22 12:57:06] VCPUOP_initialise results: rc1=-22 rc2=-22 rc3=-22
...
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----       8.0
(null)                                       2     0     1     --ps-d       0.0
...
(XEN) [   14.885657] General information for domain 2:
(XEN) [   14.886493]     refcnt=1 dying=2 pause_count=2
(XEN) [   14.887366]     nr_pages=2 xenheap_pages=0 dirty_cpus={} max_pages=33024
...
(XEN) [   14.893217] Memory pages belonging to domain 2:
(XEN) [   14.894103]     DomPage 000000000027db14: caf=00000001, taf=8000000000000001
(XEN) [   14.895405]     DomPage 000000000027db15: caf=00000001, taf=8000000000000001
```

In every run, `vcpu_destroy_pagetables()` freed only `l4_third` (the final `v->arch.guest_table`), while `l4_first` and `l4_second` remained permanently pinned with `caf=00000001` (1 leaked general ref after `PGC_allocated` was dropped) and `taf=8000000000000001` (`PGT_l4_page_table` with 1 leaked type ref after `relinquish_memory()` cleared `PGT_validated`), and `VCPU1` remained with `pause_flags=82` (`_VPF_in_reset | _VPF_down`).

### Normal-use check
Ran `test-pv64-x44-0003-norm` both before and immediately after the 3 reproduction runs on `XL-001N-r44` (`logs/x44-0003-norm-xen44.log`, `logs/x44-0003-02-xen44-3runs.log`), and before the reproduction run on `XL-001N-r43` (`logs/x44-0003-02-xen43.log`). Immediately after Run 3 (with zombie Domains 4, 5, 6 present), `test-pv64-x44-0003-norm` ran as Domain 7, printed `Normal VCPUOP_initialise(1) + VCPUOP_up(1) ok: ap_ran=1` (`SUCCESS`), and was completely destroyed with zero remaining pages (`xl list` still showed only `Domain-0` and the earlier zombie Domains `4`, `5`, `6`):
```text
[2026-12-22 12:56:01] Normal VCPUOP_initialise(1) + VCPUOP_up(1) ok: ap_ran=1
[2026-12-22 12:56:01] Success: PV64 normal VCPUOP_initialise + teardown clean
[2026-12-22 12:56:01] Test result: SUCCESS
...
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----      12.4
(null)                                       4     0     1     --ps-d       0.0
(null)                                       5     0     1     --ps-d       0.0
(null)                                       6     0     1     --ps-d       0.0
```

### Evidence tier
Live pre-fix hypervisor observation in nested `xenlab` (`xen44` Xen 4.22.0-1 release 3/3 runs and `xen43` Xen 4.19.6-9 release 1/1 run) paired with live PV64 2-vCPU normal-use control runs on the same hypervisors.
