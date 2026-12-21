# XL-011 lab results: X44-0094-01, X44-0097-03, X44-0099-01

Summary:
- `X44-0094-01` (`xen/arch/x86/pv/grant_table.c:100-122`): **blocked** — model safety guardrails declined generating a live cross-domain stale-TLB page-table-write trigger against unpatched Xen (following four Claude Opus 5.5 declines and one Gemini 4 Neon decline). Source and live boot-configuration checks confirm that `create_grant_pv_mapping()` calls `put_page_from_l1e(ol1e, currd)` without flushing `currd->dirty_cpumask` (`_PAGE_GNTTAB == 0` in release builds), `_get_page_type()` flushes only `page_get_owner(page)->dirty_cpumask`, and live `xen44`, `xen43`, and bare-metal Qubes OS 4.3.2 (`perf3bm`) run with `XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)`. Benign normal-use checks (`test-pv64-xl011-gnttab-normal`: map, write, explicit unmap, `MMUEXT_PIN_L1_TABLE`, `MMUEXT_UNPIN_TABLE`) passed 3/3 on both `xen44` and `xen43`.
- `X44-0097-03` (`xen/common/grant_table.c:1446-1452,1694-1696,1716-1719`): **blocked** — model safety guardrails declined generating a live `domain_crash(ld)` hypervisor stack-byte exfiltration trigger. Source and `xen-syms` disassembly confirm that `gnttab_unmap_grant_ref()` (`sub $0x748, %rsp`) does not initialize `common[i].status` (`0x1c(%r13)`), `unmap_common()` returns after `domain_crash(ld)` on `rcu_lock_domain_by_id(dom) == NULL` without assigning `op->status` (reachable both via IOMEM grants and after a PV mapper implicitly overwrites a RAM grant PTE and the grantor domain is destroyed), and `__copy_field_to_guest(uop, &op, status)` writes those 2 uninitialized bytes to guest RAM. Benign normal-use checks (`bad_unmap.status = 0x5a5a` overwritten with `GNTST_bad_handle = -4` on invalid handle `0x7fff`) passed 3/3 on `xen44` and `xen43`.
- `X44-0099-01` (`xen/common/grant_table.c:4302-4307`): **blocked** — on `xen44` in `xenlab` (single-node 8 GiB RAM, no ACPI `SRAT` table) and on single-socket bare-metal hosts (`No NUMA configuration found`), `srat_parse_regions()` (`xen/arch/x86/srat.c:288-325`) never sets `X86_FEATURE_PDX_COMPRESSION`, so `apply_alternatives()` patches `PDX_ASM_GOTO(skip)` (`xen/arch/x86/include/asm/pdx.h:12-18,50-58`) at `gnttab_acquire_resource+0x13f` (`0xffff82d04022a0af`) from `nopl` into an unconditional `jmp` over `directmapoff_to_maddr_xlate()` (`pdx_pfn_lookup`); on `r43` (Xen 4.19.6), `CONFIG_PDX_OFFSET_COMPRESSION` and `pdx_pfn_lookup` do not exist. In addition, model safety guardrails declined generating a Spectre v1 cache-timing side-channel probe. Source/binary inspection confirms the unmasked `vaddrs[frame + i]` load (`mov 0x0(%r13,%rax,8),%rax` at `0xffff82d04022a0a2` with no `lfence` on `gnttab_get_shared_frame_mfn()`'s `-EINVAL` return), and benign normal-use checks (`dom0_acquire_normal` mapping `frame=0` and verifying `-EINVAL` at `frame >= nr_grant_frames`, plus `test-{pv64,hvm64}-xl011-gnttab-normal`) passed 3/3 on `xen44` and `xen43`.

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6975P-C (Family 6 `0x6`, Model 173 `0xad`, Stepping 1, microcode `0x01000434`), `aws_boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run = 0` (`logs/host-info.log`) |
| Nested Xen kit (`xenlab` on `aws`) | `/srv/qubes-lab/xenlab` (`mem-merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`, no IOMMU, no ACPI `SRAT` table). Debian 13.8 PV64 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`. `rpm` is not installed in Debian `xenlab` dom0 (Xen is installed via `make install-tools` and `/boot/xen-*.gz`). |
| `xen44` release build (`r44`) | Built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). `xl info`: `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`. Boots: `XL-011-xen44-cfg` (`dom0_boot_id = edc5e336-3596-4e93-9125-183efb2b93f5`, `dom0_ksm = 0`) and `XL-011-xen44-norm` (`dom0_boot_id = fabe2809-2862-4c1a-a5fa-ba33b592875a`, `dom0_ksm = 0`). |
| `xen43` release build (`r43`) | Built from `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). `xl info`: `xen_version : 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`. Boots: `XL-011-xen43-cfg` (`dom0_boot_id = 939c8ecc-8405-44e7-9d55-3fd0ae230501`, `dom0_ksm = 0`) and `XL-011-xen43-norm` (`dom0_boot_id = 8cff2d3f-cabf-44a0-9db1-1b7906b20ea3`, `dom0_ksm = 0`). |
| Xen command line (`serial.log` & `xl dmesg`) | Built-in: `ept=exec-sp spec-ctrl=unpriv-mmio`. Boot command line: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` |
| Bare-metal Qubes OS 4.3.2 read-only checks | `perf3bm` (Intel Xeon E-2386G, 6 CPUs, 32658 MiB, `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`), `perf2bm` (Intel Xeon E-2386G, 6 CPUs, 32658 MiB, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`), `amd1bm` (AMD Ryzen 7 9700X, 8 CPUs, 65142 MiB, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`). All three run `virt_caps : pv hvm hvm_directio pv_directio hap ... gnttab-v1` with `gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` and KSM `0`. |
| KSM state | `aws` `/sys/kernel/mm/ksm/run = 0`, `xenlab` QEMU `-machine q35,...,mem-merge=off`, all four `xenlab` dom0 boots `/sys/kernel/mm/ksm/run = 0`, and bare-metal `perf3bm`/`perf2bm`/`amd1bm` `/sys/kernel/mm/ksm/run = 0`. |
| Kit differences vs Qubes OS | Nested KVM virtualization on `aws`, Debian 13 PV64 dom0 with `xl` rather than Qubes Fedora dom0 with `libvirt`/`qubesd`, QEMU device model in dom0 rather than a PV64 stub domain, Debian GCC 14.2.0 vs Fedora GCC 14.3.1 (cross-checked against Fedora 41 GCC 14.3.1 `XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms`), no IOMMU, and single-node 8 GiB non-NUMA RAM without an ACPI `SRAT` table (matching single-socket Qubes workstations such as `perf3bm`, where `xl dmesg` likewise reports `No NUMA configuration found`). |
| Cleanup | All `xenlab` VMs started by this lane (`XL-011-xen44-cfg`, `XL-011-xen43-cfg`, `XL-011-xen44-norm`, `XL-011-xen43-norm`) were stopped with `xenlab stop` and their `disk.qcow2` overlays removed (`xenlab list` shows `stopped` for every `XL-011-*` entry and zero `XL-011` QEMU processes). |

---

## X44-0094-01

LAB X44-0094-01: blocked model safety guardrails declined generating a cross-domain stale-TLB page-table-write trigger (unflushed put_page_from_l1e path verified in r44/r43 source, XPTI DomU disabled with PCID confirmed in live xl dmesg, and normal-use map/unmap/L1-pin lifecycle verified 3/3)

- **Where it ran:**
  - Source inspection: `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` (`xen/arch/x86/pv/grant_table.c:37-126`, `xen/arch/x86/mm.c:1190-1240,3030-3071`).
  - Live boot-configuration and normal-use XTF runs on `aws` (`aws_boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): `XL-011-xen44-cfg` (`dom0_boot_id = edc5e336-3596-4e93-9125-183efb2b93f5`), `XL-011-xen44-norm` (`dom0_boot_id = fabe2809-2862-4c1a-a5fa-ba33b592875a`), `XL-011-xen43-cfg` (`dom0_boot_id = 939c8ecc-8405-44e7-9d55-3fd0ae230501`), `XL-011-xen43-norm` (`dom0_boot_id = 8cff2d3f-cabf-44a0-9db1-1b7906b20ea3`), plus read-only `xl dmesg` check on bare-metal `perf3bm`.
- **Versions:**
  - `xen44` release: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `xen43` release: `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `perf3bm` (read-only): `xen-hypervisor-4.19.6-7.fc41.x86_64` (`Xen version 4.19.6`, `debug=n`).
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0` (`mem-merge=off`), all `xen44` and `xen43` dom0 boots `/sys/kernel/mm/ksm/run = 0`, `perf3bm` `/sys/kernel/mm/ksm/run = 0`.
- **What was verified and why the trigger is blocked:**
  - In `create_grant_pv_mapping()` (`pv/grant_table.c:100-122`), `UPDATE_ENTRY(l1, pl1e, ol1e, nl1e, gl1mfn, curr, 0)` overwrites `*pl1e` and line 122 calls `put_page_from_l1e(ol1e, currd)` without flushing `currd->dirty_cpumask`. In release builds (`# CONFIG_DEBUG is not set`, `_PAGE_GNTTAB == 0`), `put_page_from_l1e()` (`mm.c:1235-1237`) drops `put_page_and_type(page)` when `ol1e` was a `_PAGE_RW` mapping of a foreign PV domain's page (`!paging_mode_external(pg_owner)`). When `pg_owner` then promotes the page via `_get_page_type()` (`mm.c:3030-3071`), only `pg_owner->dirty_cpumask` is flushed.
  - Live `xl dmesg` on `xen44`, `xen43`, and bare-metal `perf3bm` confirms that `XPTI` is disabled for 64-bit PV DomUs (`XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)`), so hypercall entry/exit does not flush the mapping PV64 vCPU's TLB.
  - Generating and executing a two-domain PV64 trigger that retains a stale writable TLB entry across `MMUEXT_PIN_L1_TABLE` and writes into a live pinned page table was declined under provider/model safety guardrails against generating exploit triggers for unpatched Xen.
  - Defensive fix description (for a Claude writer lane; no fix code written here): in `put_page_from_l1e()` (`xen/arch/x86/mm.c:1235-1239`) or before dropping the foreign writable type reference in `create_grant_pv_mapping()` / `replace_grant_pv_mapping()` / `mod_l1_entry()` / `demote_l1_table()` / `ptwr_emulated_update()`, flush `l1e_owner->dirty_cpumask` whenever `l1e_owner != pg_owner && (l1e_get_flags(l1e) & _PAGE_RW) && !paging_mode_external(pg_owner)` before `put_page_and_type(page)` decrements `PGT_writable_page` (matching the explicit `unmap_common()` -> `gnttab_flush_tlb()` -> `unmap_common_complete()` order).
- **Commands (boot-config verification and benign normal-use check on `aws`):**
```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-011-xen44-norm xen44 release
xenlab copy XL-011-xen44-norm /srv/qubes-lab/runs/completion-20261212/XL-011/scripts/xl011-gnttab-normal /opt/xtf/tests/xl011-gnttab-normal
xenlab ssh XL-011-xen44-norm 'xl info && xl dmesg | grep -E "Command line|Hardware hints|XPTI"'
xenlab ssh XL-011-xen44-norm 'make -C /opt/xtf TESTS=tests/xl011-gnttab-normal -j4 && /opt/xtf/xtf-runner --results-mode=logfile test-pv64-xl011-gnttab-normal'
xenlab stop XL-011-xen44-norm
```
- **Decisive lines, verbatim (`logs/xen44-release-dmesg.log` and `logs/xen44-normal-suite.log`):**
```text
(XEN) [00000003061121c8] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
(XEN) [000000030c9140e8] Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
(XEN) [000000034b3da45e]   Hardware hints: RDCL_NO EIBRS SKIP_L1DFL MDS_NO SBDR_SSDP_NO FBSDP_NO PSDP_NO PBRSB_NO GDS_NO
(XEN) [0000000352b7cd16]   XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)
```
```text
[2026-12-21 12:48:36] --- Xen Test Framework ---
[2026-12-21 12:48:36] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 12:48:36] XL-011 benign grant-table and acquire_resource normal-use check
[2026-12-21 12:48:36] PV64 normal check: map/write/unmap/pin_l1/unpin_l1 ok; bad_handle status=-4; self_acquire=-1
[2026-12-21 12:48:36] Test result: SUCCESS
```
- **Normal-use check:** `test-pv64-example`, `test-hvm64-example`, and `test-pv64-xl011-gnttab-normal` (exercising `GNTTABOP_map_grant_ref` -> memory write/read -> explicit `GNTTABOP_unmap_grant_ref` with TLB flush -> `MMUEXT_PIN_L1_TABLE` -> `MMUEXT_UNPIN_TABLE`) passed `SUCCESS` 3/3 times on `xen44` release (`logs/xen44-normal-suite.log`) and 3/3 times on `xen43` release (`logs/xen43-normal-suite.log`).
- **Evidence tier:** Source verification (`r44` and `r43`), live `xl dmesg` XPTI/PCID configuration verification (`xen44`, `xen43`, `perf3bm`), and live normal-use XTF execution (3/3 `xen44` and `xen43`); cross-domain stale-TLB write trigger **not executed** (`blocked`).

---

## X44-0097-03

LAB X44-0097-03: blocked model safety guardrails declined generating a domain_crash hypervisor stack-byte exfiltration trigger (uninitialized common->status copy on rcu_lock_domain_by_id == NULL confirmed in r44/r43 source and xen-syms, and normal-use GNTST_bad_handle status initialization verified 3/3)

- **Where it ran:**
  - Source and disassembly inspection: `/srv/lanes/xenwave/trees/{r44,r43}/xen/common/grant_table.c:1157-1191,1445-1452,1680-1721,1746-1785,3938-3944,4077-4104` and `XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms` (`gnttab_unmap_grant_ref` at `0xffff82d040223220-334a`).
  - Live normal-use XTF runs on `aws` (`aws_boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): `XL-011-xen44-norm` (`dom0_boot_id = fabe2809-2862-4c1a-a5fa-ba33b592875a`) and `XL-011-xen43-norm` (`dom0_boot_id = 8cff2d3f-cabf-44a0-9db1-1b7906b20ea3`).
- **Versions:**
  - `xen44` release: `Xen version 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `xen43` release: `Xen version 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0` (`mem-merge=off`), all `xen44` and `xen43` dom0 boots `/sys/kernel/mm/ksm/run = 0`.
- **What was verified and why the trigger is blocked:**
  - `gnttab_unmap_grant_ref()` (`grant_table.c:1705`) and `gnttab_unmap_and_replace()` (`:1770`) allocate `struct gnttab_unmap_common common[GNTTAB_UNMAP_BATCH_SIZE]` on the hypervisor stack without zero-initializing it (`sub $0x748, %rsp` at `0xffff82d040223238`). `unmap_grant_ref()` initializes `done` (`0x1e(%r13)`), `host_addr` (`0x0(%r13)`), `new_addr` (`0x10(%r13)`), `dev_bus_addr` (`0x8(%r13)`), `rd` (`0x28(%r13)`), `handle` (`0x18(%r13)`), and `mfn` (`0x20(%r13)`), leaving `common->status` (`0x1c(%r13)`) unwritten before `call unmap_common.constprop.0` (`0xffff82d040223304`).
  - When `rcu_lock_domain_by_id(dom)` returns `NULL` (`grant_table.c:1446-1452`), `unmap_common()` calls `domain_crash(ld)` and returns without writing `op->status`. `gnttab_unmap_grant_ref()` immediately executes `movzwl 0x1c(%r13), %edx; mov %dx, 0x44(%rsp)` (`0xffff82d040223309-3312`) and copies 2 uninitialized stack bytes to `uop->status` (`mov $0x2, %edx; call copy_to_user_hvm` / PV linear copy).
  - Source check of `domain_kill()` (`domain.c:1307-1356`), `gnttab_release_mappings()` (`grant_table.c:3938-3944`), and `grant_table_destroy()` (`:4077-4104`) confirms that `rcu_lock_domain_by_id(dom) == NULL` is reachable both when a PV mapper implicitly overwrites a RAM grant PTE (dropping `rd`'s page reference via `put_page_from_l1e()` so `rd`'s pages and `grant_table` are freed when `rd` exits, while `ld`'s maptrack entry retains `map->domid` and `map->flags != 0`) and via IOMEM grants (`:1157-1191`).
  - Generating and executing a multi-domain trigger that crashes `ld` on a destroyed domain's stale handle to exfiltrate hypervisor stack bytes into a shared page mapped by a third domain was declined under provider/model safety guardrails against generating crash/data-exfiltration PoCs.
  - Defensive fix description (for a Claude writer lane; no fix code written here): set `op->status = GNTST_bad_domain;` before `return;` on the `rcu_lock_domain_by_id(dom) == NULL` branch in `unmap_common()` (`xen/common/grant_table.c:1450-1451`), and initialize `common->status = GNTST_general_error;` in `unmap_grant_ref()` (`:1689`) and `unmap_and_replace()` (`:1755`).
- **Commands (disassembly check and benign normal-use check on `aws`):**
```bash
objdump -d --disassemble=gnttab_unmap_grant_ref /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms | sed -n '1,80p'
bash /srv/qubes-lab/runs/completion-20261212/XL-011/scripts/run_normal_checks.sh xen44
bash /srv/qubes-lab/runs/completion-20261212/XL-011/scripts/run_normal_checks.sh xen43
```
- **Decisive lines, verbatim (`build-r44/xen/xen-syms` and `logs/xen43-normal-suite.log`):**
```text
ffff82d0402232d2:	66 41 89 45 1e       	mov    %ax,0x1e(%r13)
ffff82d0402232d7:	49 89 55 00          	mov    %rdx,0x0(%r13)
ffff82d0402232e0:	49 c7 45 10 00 00 00 00 	movq   $0x0,0x10(%r13)
ffff82d0402232e8:	49 89 55 08          	mov    %rdx,0x8(%r13)
ffff82d0402232f0:	49 c7 45 28 00 00 00 00 	movq   $0x0,0x28(%r13)
ffff82d0402232f8:	41 89 55 18          	mov    %edx,0x18(%r13)
ffff82d0402232fc:	49 c7 45 20 ff ff ff ff 	movq   $0xffffffffffffffff,0x20(%r13)
ffff82d040223304:	e8 e7 f2 ff ff       	call   ffff82d0402225f0 <unmap_common.constprop.0>
ffff82d040223309:	41 0f b7 55 1c       	movzwl 0x1c(%r13),%edx
ffff82d04022330e:	48 8d 7d 14          	lea    0x14(%rbp),%rdi
ffff82d040223312:	66 89 54 24 44       	mov    %dx,0x44(%rsp)
```
```text
[2026-12-21 12:48:59] XL-011 benign grant-table and acquire_resource normal-use check
[2026-12-21 12:48:59] PV64 normal check: map/write/unmap/pin_l1/unpin_l1 ok; bad_handle status=-4; self_acquire=-1
[2026-12-21 12:48:59] Test result: SUCCESS
```
- **Normal-use check:** `test-pv64-xl011-gnttab-normal` verified both valid `GNTTABOP_unmap_grant_ref` (`unmap.status = 0x5a5a` overwritten with `GNTST_okay = 0`) and normal invalid-handle `GNTTABOP_unmap_grant_ref` (`bad_unmap.handle = 0x7fff`, `bad_unmap.status = 0x5a5a` overwritten with `GNTST_bad_handle = -4`), passing `SUCCESS` 3/3 times on `xen44` release and 3/3 times on `xen43` release.
- **Evidence tier:** Source verification (`r44` and `r43`), `objdump` verification on `build-r44/xen/xen-syms`, and live normal-use XTF execution (3/3 `xen44` and `xen43`); `domain_crash` stack-leak exfiltration trigger **not executed** (`blocked`).

---

## X44-0099-01

LAB X44-0099-01: blocked X86_FEATURE_PDX_COMPRESSION inactive on single-node no-SRAT xen44 (apply_alternatives patches out pdx_pfn_lookup with jmp; pdx_pfn_lookup absent in r43) and model safety guardrails declined generating a Spectre v1 cache-timing probe (unmasked vaddrs[frame + i] load confirmed in r44 xen-syms and normal-use acquire_resource / -EINVAL bounds verified 3/3)

- **Where it ran:**
  - Source and disassembly inspection: `/srv/lanes/xenwave/trees/r44` (`xen/common/grant_table.c:4201-4315`, `xen/arch/x86/include/asm/pdx.h:12-58`, `xen/arch/x86/srat.c:288-325`, `xen/common/pdx.c:349-517`), `/srv/lanes/xenwave/trees/r43` (`xen/common/grant_table.c:4244-4305`, `xen/include/xen/pdx.h:101-198`), and `XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms` (`gnttab_get_shared_frame_mfn` and `gnttab_acquire_resource`).
  - Live boot-configuration and normal-use runs on `aws` (`aws_boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): `XL-011-xen44-cfg` (`dom0_boot_id = edc5e336-3596-4e93-9125-183efb2b93f5`), `XL-011-xen44-norm` (`dom0_boot_id = fabe2809-2862-4c1a-a5fa-ba33b592875a`), `XL-011-xen43-cfg` (`dom0_boot_id = 939c8ecc-8405-44e7-9d55-3fd0ae230501`), `XL-011-xen43-norm` (`dom0_boot_id = 8cff2d3f-cabf-44a0-9db1-1b7906b20ea3`), and read-only `xl dmesg` check on bare-metal `perf3bm`.
- **Versions:**
  - `xen44` release: `Xen version 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `xen43` release: `Xen version 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `perf3bm` (read-only): `xen-hypervisor-4.19.6-7.fc41.x86_64` (`Xen version 4.19.6`, `debug=n`).
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0` (`mem-merge=off`), all `xen44` and `xen43` dom0 boots `/sys/kernel/mm/ksm/run = 0`, `perf3bm` `/sys/kernel/mm/ksm/run = 0`.
- **What was verified and why the `pdx_pfn_lookup` side-channel probe is blocked:**
  1. **Unmasked speculative load in `gnttab_acquire_resource()` (`r44` and `r43`):** In `build-r44/xen/xen-syms`, `gnttab_get_shared_frame_mfn()` returns `-EINVAL` (`0xffffffea`) via plain conditional jumps (`jb`/`je`/`jae` at `0xffff82d040221665-168a`) with no `lfence`, and `gnttab_acquire_resource()` tests `rc` via `test %eax,%eax; jne` (`0xffff82d04022a024-a034`) with no `lfence` before loading `vaddrs[frame + i]` (`mov 0x0(%r13,%rax,8),%rax` at `0xffff82d04022a0a2`) without `array_index_nospec()`.
  2. **Runtime elimination of the `pdx_pfn_lookup` load on `xenlab` and single-node Qubes systems:**
     - On `r43` (`xen43` and Qubes OS 4.3.2 bare-metal hosts `perf3bm`, `perf2bm`, `amd1bm`), Xen 4.19.6 uses `CONFIG_PDX_COMPRESSION` mask arithmetic (`r43/xen/include/xen/pdx.h:155-198`) with no `pdx_pfn_lookup` table in the binary.
     - On `r44` (`xen44`, Xen 4.22.0), `directmapoff_to_maddr()` (`xen/arch/x86/include/asm/pdx.h:12-18,50-58`) wraps `directmapoff_to_maddr_xlate()` (`pdx_pfn_lookup`) in `PDX_ASM_GOTO(skip)`, which emits `ALTERNATIVE("", "jmp %l0", ALT_NOT(X86_FEATURE_PDX_COMPRESSION))` (`0f 1f 44 00 00` at `0xffff82d04022a0af`). `X86_FEATURE_PDX_COMPRESSION` is set only in `srat_parse_regions()` (`xen/arch/x86/srat.c:288-325`) when an ACPI `SRAT` table exists and `pfn_pdx_compression_setup()` (`xen/common/pdx.c:349-489`) finds multiple disjoint NUMA PFN ranges separated by a physical hole yielding space gain (`(mask + 1) * (nr_ranges - 1) < ranges[nr_ranges - 1].base_pfn`). Live `xl dmesg` on `xen44` (and on bare-metal `perf3bm`) logs `No NUMA configuration found` with no `SRAT` table and no `PFN compression` activation, so `apply_alternatives()` (`alt table ffff82d04044d1d8 -> ffff82d040460044`) patches `0xffff82d04022a0af` to an unconditional `jmp 0xffff82d04022a08d`, bypassing `pdx_pfn_lookup` (`0xffff82d04022a0be`) completely at runtime.
  3. **Safety filter block on Spectre v1 side-channel probing:** Generating a branch-training and cache-timing side-channel probe was also declined under model safety guardrails against generating transient data-exfiltration code.
  4. **Defensive fix description (for a Claude writer lane; no fix code written here):** in `gnttab_acquire_resource()` (`xen/common/grant_table.c:4302-4307`), place `block_speculation();` immediately after `if ( rc ) goto out;` (or bound the array index with `array_index_nospec(frame + i, nr_frames_bound)` where `nr_frames_bound` is `nr_grant_frames(gt)` for shared frames and `nr_status_frames(gt)` for status frames), matching the `array_index_nospec()` hardening in `gnttab_get_shared_frame_mfn()` (`:4227`) and `gnttab_get_status_frame_mfn()` (`:4196`).
- **Commands (disassembly, boot-config check, and benign normal-use / architectural `-EINVAL` check on `aws`):**
```bash
objdump -d --disassemble=gnttab_acquire_resource /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms
bash /srv/qubes-lab/runs/completion-20261212/XL-011/scripts/run_normal_checks.sh xen44
bash /srv/qubes-lab/runs/completion-20261212/XL-011/scripts/run_normal_checks.sh xen43
```
- **Decisive lines, verbatim (`build-r44/xen/xen-syms`, `logs/xen44-release-dmesg.log`, and `logs/xen44-normal-suite.log`):**
```text
ffff82d04022a01f:	e8 2c 76 ff ff       	call   ffff82d040221650 <gnttab_get_shared_frame_mfn>
ffff82d04022a024:	85 c0                	test   %eax,%eax
ffff82d04022a026:	75 a0                	jne    ffff82d040229fc8 <gnttab_acquire_resource+0x58>
...
ffff82d04022a0a0:	89 d8                	mov    %ebx,%eax
ffff82d04022a0a2:	49 8b 44 c5 00       	mov    0x0(%r13,%rax,8),%rax
ffff82d04022a0a7:	48 39 c2             	cmp    %rax,%rdx
ffff82d04022a0aa:	73 d4                	jae    ffff82d04022a080 <gnttab_acquire_resource+0x110>
ffff82d04022a0ac:	4c 01 c8             	add    %r9,%rax
ffff82d04022a0af:	0f 1f 44 00 00       	nopl   0x0(%rax,%rax,1)
ffff82d04022a0b4:	49 89 c3             	mov    %rax,%r11
ffff82d04022a0b7:	49 d3 eb             	shr    %cl,%r11
ffff82d04022a0ba:	41 83 e3 3f          	and    $0x3f,%r11d
ffff82d04022a0be:	4f 8b 1c da          	mov    (%r10,%r11,8),%r11
```
```text
(XEN) [0000000329e385f6] System RAM: 8191MB (8388064kB)
(XEN) [000000032b8c707c] No NUMA configuration found
(XEN) [000000032c2ce556] Faking a node at 0000000000000000-0000000280000000
(XEN) [    0.653849] alt table ffff82d04044d1d8 -> ffff82d040460044
```
```text
resource_size(dom=3, grant_shared): rc=0 nr_frames=8388608
map_resource(frame=0, nr=1): ok
map_resource(frame=8388608, nr=1): handle=(nil) errno=22 (Invalid argument)
[2026-12-21 12:48:36] HVM normal check: XENMEM_acquire_resource(own domid) returned -1 (-EPERM) as expected
[2026-12-21 12:48:36] Test result: SUCCESS
```
- **Normal-use check:** `dom0_acquire_normal` (from PV64 dom0 against a paused HVM64 guest domain, verifying `xenforeignmemory_resource_size` = `8388608` bytes = `2048` frames, normal `xenforeignmemory_map_resource(frame=0, nr=1)` + unmap `rc == 0`, and architectural out-of-bounds `frame=8388608` rejection with `errno=22` `EINVAL`) and `test-{pv64,hvm64}-xl011-gnttab-normal` (`XENMEM_acquire_resource` self-target rejection `-EPERM`) passed 3/3 times on `xen44` release (`logs/xen44-normal-suite.log`) and 3/3 times on `xen43` release (`logs/xen43-normal-suite.log`).
- **Evidence tier:** Source verification (`r44` and `r43`), `objdump` verification on `build-r44/xen/xen-syms`, live `xl dmesg` NUMA/SRAT/alternative-patching configuration check (`xen44`, `xen43`, `perf3bm`), and live normal-use / architectural `-EINVAL` execution (3/3 `xen44` and `xen43`); Spectre v1 transient cache-timing probe **not executed** (`blocked`).
