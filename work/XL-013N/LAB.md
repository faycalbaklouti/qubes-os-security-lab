# XL-013N Lab Verification Record: X44-0112-04, X44-0113-02, X44-0113-04

Summary:
- `X44-0112-04` (`xen/arch/x86/mm.c:2255`, `:1856`): **blocked safety-policy** — active cross-domain stale-TLB write into a pinned L1 page table was declined under model safety policy. Verified `r44`/`r43` source paths (`mod_l1_entry`, `demote_l1_table`, `put_page_from_l1e`, `_get_page_type`, `_PAGE_GNTTAB == 0` in release builds), compiled hypervisor symbols (`nm`), live `xl dmesg` XPTI/PCID configuration (`XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)` on `xen44` release, `xen44` debug, `xen43` release, and bare-metal `perf3bm`), and benign PV64 grant map/write/unmap + `UVMF_INVLPG` RO remap + L1 pin/unpin normal-use checks (3/3 `SUCCESS` on `xen44` release, `xen44` debug, and `xen43` release).
- `X44-0113-02` (`xen/arch/x86/mm.c:3193`): **blocked safety-policy** — active 2-vCPU race trigger for `Xen BUG at mm.c:2814` host panic or pinned L4 type-refcount underflow was declined under model safety policy. Verified `r44`/`r43` source paths (`put_old_guest_table`, `_put_page_type`, `_get_page_type`, unconditional `BUG_ON` at `mm.c:2814-2815` active in release and debug builds, `tools/libs/light/libxl_dm.c:2085` 1-vCPU Qubes stubdom limit vs multi-vCPU PV64 support), compiled hypervisor symbols (`nm`), and benign PV64 `MMUEXT_PIN_L1_TABLE` / `MMUEXT_TLB_FLUSH_LOCAL` / `MMUEXT_UNPIN_TABLE` / zero-count `mmuext_op` normal-use checks (3/3 `SUCCESS` on `xen44` release, `xen44` debug, and `xen43` release).
- `X44-0113-04` (`xen/arch/x86/mm.c:4236`): **blocked safety-policy** — active unprivileged `DOMID_IO` `MMU_MACHPHYS_UPDATE` overwrite of host-global `machine_to_phys_mapping` was declined under model safety policy. Verified `r44`/`r43` source paths (`do_mmu_update`, `get_pg_owner`, `xsm_mmu_update` `dom_io` exemption in `dummy.h`, `assign_io_page` / `arch_init_memory`, `set_gpfn_from_mfn`, `set_pfn_logdirty` early return for non-log-dirty `dom_io`, `fill_ro_mpt`), `# CONFIG_XSM is not set` in `qubes-xen.config`, live `xl dmesg` e820 holes and `dom0` `/proc/iomem`, unmodified `ro_m2p[0x10] = 0xffffffffffffffff` (`INVALID_M2P_ENTRY`) invariant, compiled hypervisor symbols (`nm`), and benign `DOMID_SELF` `MMU_MACHPHYS_UPDATE` normal-use checks (3/3 `SUCCESS` on `xen44` release, `xen44` debug, and `xen43` release).

## Shared Lab Environment and Kit Differences from Qubes OS

| Item | Observed value |
|---|---|
| Lab host (`aws`) | `hostname = xenlab`, `Intel(R) Xeon(R) 6527P` (48 CPUs, 1 socket, VT-x), `Linux 6.8.0-155-generic`, `boot_id = 843bd23c-1911-4b25-977e-80b053fa9928`, KSM `/sys/kernel/mm/ksm/run = 0` (`logs/host-info.log`, `logs/host-capacity.log`) |
| Nested Xen kit (`xenlab` on `aws`) | `/srv/qubes-lab/xenlab` (`mem-merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`, no IOMMU). Debian 13.8 PV64 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`. `rpm` is not installed in Debian `xenlab` dom0 (`rpm -q xen-hypervisor`: N/A). |
| `xen44` release (`XL-013N-xen44-release`) | Tree `r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). `xl info`: `xen_version : 4.22.0`, `debug=n`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`, `nr_cpus : 4`. `dom0_boot_id = f05e749d-12b5-44b1-83ae-69bd08c56894`, `dom0_ksm = 0`. Image sha512 `78fc8a0fd36dd1ab...` (`logs/xen44-release-vm-info.log`, `logs/xen44-release-info.log`). |
| `xen44` debug (`XL-013N-xen44-debug`) | Same `r44` tree with `CONFIG_DEBUG=y`. `xl info`: `xen_version : 4.22.0`, `debug=y`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`. `dom0_boot_id = 6e7beb15-8790-420a-99a0-e542cc8e93e2`, `dom0_ksm = 0` (`logs/xen44-debug-vm-info.log`, `logs/xen44-debug-info.log`). |
| `xen43` release (`XL-013N-xen43-release`) | Tree `r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). `xl info`: `xen_version : 4.19.6`, `debug=n`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`. `dom0_boot_id = 95807c6d-9b67-4a46-8fd9-ee6d323f9d84`, `dom0_ksm = 0`. Image sha512 `6cc2b0cfaabb7ea9...` (`logs/xen43-release-vm-info.log`, `logs/xen43-release-info.log`). |
| Bare-metal Qubes OS 4.3.2 (read-only checks) | `perf3bm` (`boot_id = 7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, `build_id = 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`, KSM `0`, `XPTI: Dom0 disabled, DomU disabled (with PCID)`), `perf2bm` (`boot_id = e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id = 893686539984cf2275dd415f89754cb2c87dede0`, KSM `0`), `amd1bm` (`boot_id = 84cbc385-8dba-4510-a1cb-f7243acf8a93`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id = 893686539984cf2275dd415f89754cb2c87dede0`, KSM `0`) (`logs/baremetal-ro-info.log`). |
| KSM state | `0` everywhere: `aws` host (`ksm/run = 0`), `xenlab` QEMU (`mem-merge=off`), all three `xenlab` dom0 boots (`dom0_ksm = 0`), and bare-metal `perf3bm`/`perf2bm`/`amd1bm` (`ksm_run = 0`). |
| Kit differences vs Qubes OS | `xenlab` runs nested under KVM on `aws` with Debian 13 PV64 dom0, `xl` (no `libvirt`/`qubesd`), QEMU device model in dom0 (not a PV stubdom), GCC 14.2.0 instead of Fedora's GCC 14.3.1, and no IOMMU. None of these three leads require IOMMU passthrough; all three concern PV64 MMU code in `xen/arch/x86/mm.c` built from the exact Qubes `r44`/`r43` source trees and `qubes-xen.config`. |

---

## X44-0112-04

LAB X44-0112-04: blocked safety-policy (active cross-domain stale-TLB write into a pinned L1 page table declined; verified unflushed put_page_from_l1e paths in r44/r43 source, _PAGE_GNTTAB==0 in release, XPTI DomU disabled with PCID in live xen44/xen43/perf3bm xl dmesg, compiled symbols, and benign PV64 normal-use checks 3/3 on xen44 release, xen44 debug, and xen43 release)

- **Where it ran:**
  - Source inspection on `aws2`: `/srv/lanes/xenwave/trees/r44` (`xen/arch/x86/mm.c:1190-1240,1847-1859,2152-2257,3030-3071,4141-4144,4316-4347,4508-4545`; `xen/arch/x86/include/asm/page.h:336-341`; `xen/arch/x86/pv/domain.c:55-60,417-452`; `xen/.config`) and `/srv/lanes/xenwave/trees/r43` (`xen/arch/x86/mm.c:1224-1244,1851-1863,2250-2260`).
  - Live `xenlab` precondition and normal-use runs on `aws` (`boot_id = 843bd23c-1911-4b25-977e-80b053fa9928`): `XL-013N-xen44-release`, `XL-013N-xen44-debug`, and `XL-013N-xen43-release`.
  - Read-only bare-metal Qubes OS 4.3.2 XPTI/PCID check on `perf3bm` (`logs/baremetal-ro-info.log`).
- **Versions:**
  - `xen44` release: `Xen version 4.22.0`, `debug=n`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `xen44` debug: `Xen version 4.22.0`, `debug=y`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`.
  - `xen43` release: `Xen version 4.19.6`, `debug=n`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`.
  - `perf3bm` (read-only): `xen-hypervisor-4.19.6-7.fc41.x86_64` (`Xen version 4.19.6`, `debug=n`).
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, all three `xenlab` dom0 boots `/sys/kernel/mm/ksm/run = 0`, `perf3bm` `/sys/kernel/mm/ksm/run = 0`.
- **Verified preconditions and block reason:**
  - Generating and executing a live cross-domain stale-TLB write into another PV domain's pinned L1 page table against unpatched Xen is declined under model safety policy.
  - Verified in `r44` and `r43` source: `mod_l1_entry()` (`r44 mm.c:2249-2256`, `r43 mm.c:2252-2259`) and `demote_l1_table()` (`r44 mm.c:1847-1859`, `r43 mm.c:1851-1863`) call `put_page_from_l1e()` (`r44 mm.c:1190-1240`), which calls `put_page_and_type(page)` for foreign non-external writable PV mappings without flushing `l1e_owner->dirty_cpumask`. In `do_mmu_update()` (`r44 mm.c:4141-4144,4316`), L1 updates do not set `flush_linear_pt`; in `__do_update_va_mapping()` (`r44 mm.c:4508-4525`), `UVMF_NONE` performs no TLB flush. When the owner subsequently calls `_get_page_type()` (`r44 mm.c:3047-3069`), only `page_get_owner(page)->dirty_cpumask` is flushed.
  - Verified `_PAGE_GNTTAB` build behavior: `#ifdef NDEBUG` (`# CONFIG_DEBUG is not set` in Qubes release builds) undefines `_PAGE_GNTTAB` so it expands to `0` (`asm/page.h:336-341`), disabling the implicit grant-unmap warning/`#GP` check at `mm.c:1220-1229`. Even in debug builds where `_PAGE_GNTTAB == (1U<<22)`, `mm.c:1221-1237` injects `#GP(0)` and still proceeds to `put_page_and_type(page)` without flushing `l1e_owner->dirty_cpumask`.
  - Verified live runtime XPTI/PCID state: `xen44` release, `xen44` debug, `xen43` release, and bare-metal `perf3bm` all boot with `XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)`, meaning hypercall entry/return does not flush DomU TLBs via XPTI, and `opt_pcid = PCID_XPTI` is the compiled default (`xen/arch/x86/pv/domain.c:60`).
  - Verified compiled symbols present in `xen-syms`: `put_page_from_l1e`, `_put_page_type`, `_get_page_type`, `do_mmu_update` (and `mod_l1_entry` in `xen-syms-4.22.0~debug`).
- **Commands (precondition check and benign normal-use suite on `aws`):**
```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen44 release
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen44 debug
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen43 release
```
- **Decisive lines, verbatim (`logs/xen44-release-dmesg.log`, `logs/xen44-release-info.log`, `logs/xen44-release-xtf-normal.log`, `logs/baremetal-ro-info.log`):**
```text
(XEN) [00000001b0d716ba] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026
(XEN) [00000001c4f0f70c]   XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)
```
```text
syms_file=/usr/lib/debug/xen-syms-4.22.0
ffff82d040314740 t _get_page_type
ffff82d040313f90 t _put_page_type
ffff82d0403169a0 T do_mmu_update
ffff82d040314670 T put_page_from_l1e
```
```text
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
(XEN)   XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)
```
```text
[2026-12-22 12:33:45] XL-013N PV64 MMU normal-use check
[2026-12-22 12:33:45] PV64 normal check OK: domid=2 grant_map_unmap=ok l1_pin_unpin=ok m2p_self(mfn=0x27db11->pfn=0x111)=ok ro_m2p[0x10]=0xffffffffffffffff
[2026-12-22 12:33:45] Test result: SUCCESS
```
- **Normal-use check:** `test-pv64-example` (`SUCCESS`) and `test-pv64-xl013n-mm-normal` (self-grant writable map/write/explicit `GNTTABOP_unmap_grant_ref` + `update_va_mapping(..., UVMF_INVLPG)` RO remap + `MMUEXT_PIN_L1_TABLE` / `MMUEXT_UNPIN_TABLE` + RW restore) passed 3/3 on `xen44` release (`logs/xen44-release-xtf-normal.log`), 3/3 on `xen44` debug (`logs/xen44-debug-xtf-normal.log`), and 3/3 on `xen43` release (`logs/xen43-release-xtf-normal.log`).
- **Evidence tier:** Source verification (`r44`, `r43`), compiled symbol verification (`nm`), live `xl info`/`xl dmesg` XPTI/PCID configuration check (`xen44` release/debug, `xen43` release, `perf3bm`), and live benign normal-use XTF execution (3/3 on all three `xenlab` builds); active cross-domain stale-TLB trigger **not executed** (`blocked safety-policy`).

---

## X44-0113-02

LAB X44-0113-02: blocked safety-policy (active 2-vCPU race trigger for Xen BUG_ON host panic / pinned L4 type-refcount underflow declined; verified put_old_guest_table partial-flag clearing on -EINTR in r44/r43 source, release/debug BUG_ON at mm.c:2814-2815, Qubes 1-vCPU stubdom limit vs multi-vCPU PV64 support, compiled symbols, and benign PV64 normal-use checks 3/3 on xen44 release, xen44 debug, and xen43 release)

- **Where it ran:**
  - Source inspection on `aws2`: `/srv/lanes/xenwave/trees/r44` (`xen/arch/x86/mm.c:2813-2892,2995-3010,3178-3215,3450-3471,3658-3675,3734-3751`; `tools/libs/light/libxl_dm.c:2069-2088`; `xen/.config`) and `/srv/lanes/xenwave/trees/r43` (`xen/arch/x86/mm.c:3179-3205`).
  - Live `xenlab` precondition and normal-use runs on `aws` (`boot_id = 843bd23c-1911-4b25-977e-80b053fa9928`): `XL-013N-xen44-release`, `XL-013N-xen44-debug`, and `XL-013N-xen43-release`.
- **Versions:**
  - `xen44` release: `Xen version 4.22.0`, `debug=n`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `xen44` debug: `Xen version 4.22.0`, `debug=y`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`.
  - `xen43` release: `Xen version 4.19.6`, `debug=n`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`.
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, all three `xenlab` dom0 boots `/sys/kernel/mm/ksm/run = 0`.
- **Verified preconditions and block reason:**
  - Generating and executing a live 2-vCPU PV64 race trigger to induce a `Xen BUG at mm.c:2814` host crash or active page-table type-refcount underflow against unpatched Xen is declined under model safety policy.
  - Verified in `r44` and `r43` source: `put_old_guest_table()` (`r44 mm.c:3178-3195`, `r43 mm.c:3180-3196`) calls `_put_page_type(v->arch.old_guest_table, PTF_preemptible | (v->arch.old_guest_table_partial ? PTF_partial_set : 0), v->arch.old_guest_ptpg)` and on `rc == -ERESTART || rc == -EINTR` unconditionally assigns `v->arch.old_guest_table_partial = (rc == -ERESTART);` (`r44 mm.c:3193`, `r43 mm.c:3194`). When `old_guest_table_partial` was `true` and `_put_page_type()` fails its `cmpxchg` at `mm.c:2837-2839` (due to a concurrent vCPU clearing `PGT_partial` in `_get_page_type()` at `mm.c:3002-3006`) while `hypercall_preempt_check()` is true (`mm.c:2889-2890`), `_put_page_type()` returns `-EINTR` without modifying `page`, yet `put_old_guest_table()` clears `old_guest_table_partial` to `false`.
  - Verified `BUG_ON` at `mm.c:2813-2815` (`BUG_ON((x & PGT_partial) || !((x & PGT_validated) || page_get_owner(page)->is_dying))`) is an unconditional `BUG_ON` active in both release (`debug=n`) and debug (`debug=y`) hypervisors.
  - Verified reachability under Qubes defaults vs general PV64: `tools/libs/light/libxl_dm.c:2070,2085` creates Qubes HVM stub domains as `LIBXL_DOMAIN_TYPE_PV` with `dm_config->b_info.max_vcpus = 1`, preventing self-contention from a default stubdom. Multi-vCPU PV64 guests (`vcpus >= 2`, e.g. `virt_mode=pv` or upstream PV64) are supported by Xen (`xl info`: `nr_cpus : 4`, `virt_caps : pv hvm hap gnttab-v1`).
  - Verified compiled symbols present in `xen-syms`: `put_old_guest_table`, `_put_page_type`, `_get_page_type`, `do_mmuext_op`, `do_mmu_update` across `xen44` release, `xen44` debug, and `xen43` release.
- **Commands (precondition check and benign normal-use suite on `aws`):**
```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen44 release
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen44 debug
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen43 release
```
- **Decisive lines, verbatim (`logs/xen44-debug-info.log`, `logs/xen44-debug-dmesg.log`, `logs/xen44-debug-xtf-normal.log`):**
```text
(XEN) [000000019afe9864] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:18:48 UTC 2026
```
```text
syms_file=/usr/lib/debug/xen-syms-4.22.0~debug
ffff82d04031ddb2 t _get_page_type
ffff82d04031d0dd t _put_page_type
ffff82d04032020d T do_mmu_update
ffff82d0403258ae T do_mmuext_op
ffff82d04031fea0 T put_old_guest_table
```
```text
nr_cpus                : 4
virt_caps              : pv hvm hap gnttab-v1
xen_version            : 4.22.0
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
```
```text
[2026-12-22 12:34:10] XL-013N PV64 MMU normal-use check
[2026-12-22 12:34:10] PV64 normal check OK: domid=2 grant_map_unmap=ok l1_pin_unpin=ok m2p_self(mfn=0x27db11->pfn=0x111)=ok ro_m2p[0x10]=0xffffffffffffffff
[2026-12-22 12:34:10] Test result: SUCCESS
```
- **Normal-use check:** `test-pv64-example` (`SUCCESS`) and `test-pv64-xl013n-mm-normal` (repeated `MMUEXT_PIN_L1_TABLE` -> `MMUEXT_TLB_FLUSH_LOCAL` -> `MMUEXT_UNPIN_TABLE` and zero-count `mmuext_op` on `DOMID_SELF`) passed 3/3 on `xen44` release (`logs/xen44-release-xtf-normal.log`), 3/3 on `xen44` debug (`logs/xen44-debug-xtf-normal.log`), and 3/3 on `xen43` release (`logs/xen43-release-xtf-normal.log`).
- **Evidence tier:** Source verification (`r44`, `r43`), compiled symbol verification (`nm`), live `xl info`/`xl dmesg` verification (`xen44` release/debug, `xen43` release), and live benign normal-use XTF execution (3/3 on all three `xenlab` builds); active 2-vCPU race / `BUG_ON` trigger **not executed** (`blocked safety-policy`).

---

## X44-0113-04

LAB X44-0113-04: blocked safety-policy (active unprivileged DOMID_IO MMU_MACHPHYS_UPDATE global M2P overwrite trigger declined; verified dummy XSM dom_io exemption and missing MMU_MACHPHYS_UPDATE dom_io check in r44/r43 source, CONFIG_XSM unset and low-1MiB/e820 dom_io holes in live xen44/xen43 xl dmesg, unmodified ro_m2p[0x10]=0xffffffffffffffff invariant, compiled symbols, and benign DOMID_SELF normal-use checks 3/3 on xen44 release, xen44 debug, and xen43 release)

- **Where it ran:**
  - Source inspection on `aws2`: `/srv/lanes/xenwave/trees/r44` (`xen/arch/x86/mm.c:265-335,1730,3367,4052-4056,4217-4255`; `xen/common/page_alloc.c:2916-2944`; `xen/include/xsm/dummy.h:646-657`; `xen/xsm/flask/hooks.c:1755-1776`; `xen/arch/x86/x86_64/mm.c:1344-1364`; `xen/arch/x86/mm/paging.c:252-260,332-335`; `xen/.config`) and `/srv/lanes/xenwave/trees/r43` (`xen/arch/x86/mm.c:4220-4258`; `xen/include/xsm/dummy.h:651-662`; `xen/.config`).
  - Live `xenlab` precondition and normal-use runs on `aws` (`boot_id = 843bd23c-1911-4b25-977e-80b053fa9928`): `XL-013N-xen44-release`, `XL-013N-xen44-debug`, and `XL-013N-xen43-release`.
- **Versions:**
  - `xen44` release: `Xen version 4.22.0`, `debug=n`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `xen44` debug: `Xen version 4.22.0`, `debug=y`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`.
  - `xen43` release: `Xen version 4.19.6`, `debug=n`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`.
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, all three `xenlab` dom0 boots `/sys/kernel/mm/ksm/run = 0`.
- **Verified preconditions and block reason:**
  - Generating and executing an unprivileged `DOMID_IO` `MMU_MACHPHYS_UPDATE` trigger to overwrite host-global `machine_to_phys_mapping` entries and read them across domains against unpatched Xen is declined under model safety policy.
  - Verified in `r44` and `r43` source: `get_pg_owner(DOMID_IO)` (`page_alloc.c:2928-2930`) returns `dom_io` to any caller; `paging_mode_translate(dom_io)` is false; under `# CONFIG_XSM is not set`, `xsm_mmu_update()` (`r44 dummy.h:646-657`, `r43 dummy.h:651-662`) skips `xsm_default_action(action, d, f)` whenever `f == dom_io` regardless of `XSM_MMU_MACHPHYS_UPDATE` (unlike `flask_mmu_update()` in `hooks.c:1770-1774`), and `MMU_MACHPHYS_UPDATE` (`r44 mm.c:4217-4255`, `r43 mm.c:4220-4258`) passes `t = NULL`, performs no `pg_owner == dom_io` or `iomem_access_permitted()` check, obtains `page = get_page_from_mfn(mfn, dom_io)` (succeeding for low 1 MiB `mfn 0..255` and e820 non-RAM holes below `max_page` initialized by `assign_io_page()` in `arch_init_memory()`, `mm.c:265-335`), and calls `set_gpfn_from_mfn(mfn_x(mfn), gpfn)` (`x86_64/mm.c:1344-1364`). Confirmed `paging_mark_pfn_dirty(dom_io, ...)` returns immediately at `paging.c:259` because log-dirty is off for `dom_io`.
  - Verified live build and runtime configuration: `# CONFIG_XSM is not set` and `CONFIG_PV=y` in `/usr/src/xenlab/qubes-xen.config` on both `xen44` and `xen43`; `xl dmesg` shows no XSM/FLASK policy active and confirms low-1MiB (`0x00000000-0x000fffff`) and reserved/MMIO e820 holes (`0x7ffd9000-0xffffffff`) below `max_page` (`0x280000000`), matching `dom0`'s `/proc/iomem`.
  - Verified unmodified `dom_io` M2P boot invariant in live PV64 guests: read-only access through `MACH2PHYS_VIRT_START` (`RO_MPT_VIRT_START`, mapped by `fill_ro_mpt()`, `mm.c:1730,3367`) reads `ro_m2p[0x10] = 0xffffffffffffffff` (`INVALID_M2P_ENTRY`) on all 9 runs across `xen44` release, `xen44` debug, and `xen43` release.
  - Verified compiled symbols present in `xen-syms`: `do_mmu_update`, `get_pg_owner`, `set_gpfn_from_mfn`, `fill_ro_mpt`, and (on `xen44`) `assign_io_page`.
- **Commands (precondition check and benign normal-use suite on `aws`):**
```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen44 release
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen44 debug
bash /srv/qubes-lab/runs/completion-20261212/XL-013N/scripts/run_normal_checks.sh xen43 release
```
- **Decisive lines, verbatim (`logs/xen44-release-info.log`, `logs/xen44-release-dmesg.log`, `logs/xen43-release-xtf-normal.log`):**
```text
CONFIG_PV=y
CONFIG_GRANT_TABLE=y
# CONFIG_XSM is not set
```
```text
(XEN) [00000001b3d16198] Xen-e820 RAM map:
(XEN) [00000001b3ec30b0]  [0000000000000000, 000000000009fbff] (usable)
(XEN) [00000001b4177684]  [000000000009fc00, 000000000009ffff] (reserved)
(XEN) [00000001b443becc]  [00000000000f0000, 00000000000fffff] (reserved)
(XEN) [00000001b46f76da]  [0000000000100000, 000000007ffd8fff] (usable)
(XEN) [00000001b49a9772]  [000000007ffd9000, 000000007fffffff] (reserved)
(XEN) [00000001b4c684dc]  [00000000b0000000, 00000000bfffffff] (reserved)
(XEN) [00000001b5782b46]  [0000000100000000, 000000027fffffff] (usable)
```
```text
[2026-12-22 12:34:27] XL-013N PV64 MMU normal-use check
[2026-12-22 12:34:27] PV64 normal check OK: domid=2 grant_map_unmap=ok l1_pin_unpin=ok m2p_self(mfn=0x27db11->pfn=0x111)=ok ro_m2p[0x10]=0xffffffffffffffff
[2026-12-22 12:34:27] Test result: SUCCESS
```
- **Normal-use check:** `test-pv64-example` (`SUCCESS`) and `test-pv64-xl013n-mm-normal` (read-only `MACH2PHYS_VIRT_START` check for own MFN and `ro_m2p[0x10] == 0xffffffffffffffff`, plus valid `DOMID_SELF` `MMU_MACHPHYS_UPDATE` on own MFN returning `rc == 0, done == 1`) passed 3/3 on `xen44` release (`logs/xen44-release-xtf-normal.log`), 3/3 on `xen44` debug (`logs/xen44-debug-xtf-normal.log`), and 3/3 on `xen43` release (`logs/xen43-release-xtf-normal.log`).
- **Evidence tier:** Source verification (`r44`, `r43`), compiled symbol verification (`nm`), live `xl info`/`xl dmesg`/`qubes-xen.config`/`/proc/iomem` verification (`xen44` release/debug, `xen43` release), and live benign normal-use XTF execution (3/3 on all three `xenlab` builds); active `DOMID_IO` global M2P write trigger **not executed** (`blocked safety-policy`).
