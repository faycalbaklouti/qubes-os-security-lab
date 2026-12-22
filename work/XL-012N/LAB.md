# XL-012N lab results: X44-0111-01, X44-0112-01, X44-0112-02

## Overview

All three leads in `R/XV-012/VERIFY.md` target `xen/arch/x86/mm.c` (`r44` Xen 4.22.0-1 and `r43` Xen 4.19.6-9):

- `X44-0111-01` (`xen/arch/x86/mm.c:1027` vs `:3122`): **blocked** (`safety-policy`) on generating an active multi-CPU race trigger to drop `_PGT_non_coherent` and bypass the XSA-402 (`CVE-2022-26364`) cache-coherency flush (additionally, nested `xenlab` runs on Intel Xeon 6527P with `-cpu host,+invtsc` where `early_init_intel()` forces `X86_FEATURE_XEN_SELFSNOOP`, while shared bare-metal AMD `amd1bm` cannot run custom instrumented hypervisors). Source, compiled hypervisor codegen (`xen-syms-4.22.0{,~debug}` and `xen-syms-4.19.6{,~debug}`), read-only bare-metal AMD (`amd1bm`, Ryzen 7 9700X) / Intel (`perf2bm`) state, and benign `l1_disallow_mask()` normal-use checks (12/12 runs across `xen44` and `xen43` release/debug) were verified.
- `X44-0112-01` (`xen/arch/x86/mm.c:1952, 1983, 2772`): **blocked** (`safety-policy`) on generating an active 2-vCPU race trigger to crash Xen at `mm.c:2814` (`BUG_ON`) or falsify `PGT_validated` on an unvalidated L3/L4 page table. Source invariants, compiled hypervisor codegen (`cmp $0x1fe` boundary check at `demote_l{3,4}_table`, unconditional `|= PGT_validated` on `-EINTR` in `_put_final_page_type`, and `old_guest_table_partial = (rc == -ERESTART)` in `put_old_guest_table`), Qubes vCPU preconditions, and benign 2-vCPU PV64 L3[0,511] pin/unpin normal-use checks (12/12 runs) were verified.
- `X44-0112-02` (`xen/arch/x86/mm.c:1588, 1604, 1795`): **blocked** (`safety-policy`) on generating an active hypercall-preemption attack sequence to leak permanent hypervisor page references (`count_info`) and create unfreeable zombie domains. Source invariants, compiled hypervisor codegen (`get_page_and_type_from_mfn` tail-calling `_get_page_type` without `put_page` when `PTF_partial_set` is set, `test; je` skipping `old_guest_table` when `i == 0` in `promote_l{3,4}_table`, and `validate_page` zeroing `type_info`), and benign PV64 L3[0,511] pin/unpin normal-use checks with clean domain teardown (`xl list`, 12/12 runs) were verified.

No fix code was written, nothing was queued in `JUDGE-QUEUE`, and both throwaway `xenlab` VMs (`XL-012N-r44` and `XL-012N-r43`) were stopped and their disk overlays deleted (`logs/06-cleanup.log`).

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Nested KVM lab host | `hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Linux `6.8.0-155-generic`, Intel Xeon 6527P (family 6, model 173), KSM `/sys/kernel/mm/ksm/run = 0` (`logs/00-host-env.log`) |
| `XL-012N-r44` (`xen44`) | Image `xen44` (`sha512` `78fc8a0fd36dd1ab...bab0e159f3`), built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). Release `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd` (`dom0_boot_id=7cf8cab6-6598-4938-9dcc-44b5fa529fdd`, KSM `0`); debug `build_id=55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5` (`dom0_boot_id=e8a63545-8c5a-4533-9f9d-d16c72b97fc7`, KSM `0`). |
| `XL-012N-r43` (`xen43`) | Image `xen43` (`sha512` `6cc2b0cfaabb7ea9...8e06e29305c907bd`), built from `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). Release `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2` (`dom0_boot_id=ade57473-1b8a-4703-a693-f8b6e54eaa6d`, KSM `0`); debug `build_id=5ad638fc94337b900b63772a1e8d43bb559474b1` (`dom0_boot_id=75822d9f-7ef8-4b6e-b1c2-b7aaa2ced49c`, KSM `0`). |
| Bare-metal Qubes OS 4.3.2 read-only checks | `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, AMD Ryzen 7 9700X, Zen 5, family 26 model 68, KSM `0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id=893686539984cf2275dd415f89754cb2c87dede0`, `/boot/xen-4.19.6.gz` `sha256` `c18b4fe5c373c12bc597d1bab92a26170dd65b08c8724564aa6c980748c07524`) and `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, Intel Xeon E-2386G, KSM `0`, same `xen-hypervisor-4.19.6-9.fc41.x86_64` RPM and `sha256`). Read-only queries only (`logs/00-baremetal-readonly.log`). |
| Kit differences vs Qubes OS | `xenlab` runs nested Xen under KVM on Intel Xeon 6527P (no IOMMU; `-cpu host,+invtsc` exposes Intel `X86_FEATURE_SS`, which `early_init_intel()` converts into forced `X86_FEATURE_XEN_SELFSNOOP`); dom0 is Debian 13.8 PV64 (`Linux 6.12.122+deb13-amd64`, `gcc 14.2.0`, `rpm -q xen-hypervisor` not applicable) with `xl`/`libxl` rather than Qubes Fedora 41 dom0 (`gcc 14.3.1`, `qubesd`/libvirt). |

---

## X44-0111-01 (`xen/arch/x86/mm.c:1027` in `r44`, `:1031` in `r43`)

LAB X44-0111-01: blocked safety-policy (active multi-CPU race PoC to drop `_PGT_non_coherent` and bypass XSA-402 cache flushing not generated due to defensive safety policy; additionally nested `xenlab` runs on Intel Xeon 6527P with forced `X86_FEATURE_XEN_SELFSNOOP` while shared bare-metal AMD `amd1bm` cannot boot custom instrumented hypervisors; source, compiled codegen, AMD/Intel hardware capabilities, and benign `l1_disallow_mask` normal-use baseline verified)

- **Where it ran:**
  - `XL-012N-r44` (`xen44` release & debug) and `XL-012N-r43` (`xen43` release & debug) on nested KVM host `xenlab` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`), plus read-only checks on bare-metal Qubes OS 4.3.2 `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`) and `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`).
- **Versions:**
  - `XL-012N-r44`: `xen_version : 4.22.0`, `gcc (Debian 14.2.0-19) 14.2.0`, release `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`, debug `build_id=55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5` (`rpm -q xen-hypervisor`: N/A on Debian dom0).
  - `XL-012N-r43`: `xen_version : 4.19.6`, `gcc (Debian 14.2.0-19) 14.2.0`, release `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2`, debug `build_id=5ad638fc94337b900b63772a1e8d43bb559474b1` (`rpm -q xen-hypervisor`: N/A on Debian dom0).
  - `amd1bm` & `perf2bm` (read-only): `xen-hypervisor-4.19.6-9.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `xen_version : 4.19.6`, `gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id=893686539984cf2275dd415f89754cb2c87dede0`.
- **KSM state:**
  - `xenlab` host `/sys/kernel/mm/ksm/run = 0` (`mem_merge=off` in QEMU); `XL-012N-r44` dom0 `/sys/kernel/mm/ksm/run = 0`; `XL-012N-r43` dom0 `/sys/kernel/mm/ksm/run = 0`; `amd1bm` `/sys/kernel/mm/ksm/run = 0`; `perf2bm` `/sys/kernel/mm/ksm/run = 0`.
- **Commands:**
```bash
scp -r /srv/lanes/XL-012N/scripts aws:/srv/qubes-lab/runs/completion-20261212/XL-012N/
ssh aws 'bash /srv/qubes-lab/runs/completion-20261212/XL-012N/scripts/run_checks.sh'
```
- **Verified preconditions and compiled codegen (`logs/01-codegen-xen44.log`, `logs/01-codegen-xen43.log`, `logs/00-baremetal-readonly.log`):**
  1. **Non-atomic 64-bit load-modify-store in `_get_page_type()` vs locked `bts` in `get_page_from_l1e()`:**
     - In `asm/mm.h:43-58`, `_PGT_validated` is bit `58` (`0x0400000000000000`) and `_PGT_non_coherent` is bit `55` (`0x0080000000000000`) of the same 64-bit word `page->u.inuse.type_info` at `struct page_info + 0x10`.
     - In both `xen-syms-4.22.0` (`mm.c:3122`) and `xen-syms-4.19.6` (`mm.c:3123`) release builds, `page->u.inuse.type_info |= PGT_validated;` compiles to an unlocked 64-bit load, register clear, and 64-bit store back to `0x10(%rbx)` (rather than a byte/bit atomic OR), while `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` (`mm.c:1027` in `r44`, `:1031` in `r43`) compiles to `lock bts %eax, 0x10(%r15)` with `%eax = 0x37` (55). In debug builds (`~debug`), `mm.c:3122/3123` compiles to an unlocked `btsq $0x3a, 0x10(...)` (still non-atomic). Any `lock bts $0x37` retiring between the load (`or 0x10(%rbx),%rax`) and store (`mov %rax,0x10(%rbx)`) is overwritten, causing `cleanup_page_mappings()` (`mm.c:2506` in `r44`, `:2509` in `r43`) to skip `cache_flush()`.
  2. **CPU feature and `xenlab` vs `amd1bm` hardware check:**
     - On `xenlab` (`GenuineIntel` Xeon 6527P, `hw_caps` word 0 `0x1fabfbff` -> bit 27 `X86_FEATURE_SS = 1`), `identify_cpu()` (`cpu/common.c:491,505`) invokes `early_init_intel()` -> `check_memory_type_self_snoop_errata()` (`cpu/intel.c:86,104,348`), which calls `setup_force_cpu_cap(X86_FEATURE_XEN_SELFSNOOP)` before `cleared_caps` (`cpuid=no-ss`) is applied at `common.c:586`. Thus `!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP)` is false on stock `xenlab` (`-cpu host,+invtsc`).
     - On bare-metal `amd1bm` (`AuthenticAMD` Ryzen 7 9700X, `hw_caps` word 0 `0x178bf3ff` -> bit 27 `0`, and `X86_FEATURE_XEN_SELFSNOOP` is never set on AMD), `!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP)` is true on the shipped `xen-hypervisor-4.19.6-9.fc41.x86_64` (`r43` patch level).
  3. **Conceptual remediation direction (no fix code written):** replace the non-atomic `page->u.inuse.type_info |= PGT_validated;` at `mm.c:3122` with atomic `set_bit(_PGT_validated, &page->u.inuse.type_info)` (and `clear_bit(_PGT_non_coherent, &page->u.inuse.type_info)` at `mm.c:3112`).
- **Decisive lines, verbatim:**
```text
# logs/01-codegen-xen44.log (xen-syms-4.22.0 release):
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:1025 (discriminator 1)
ffff82d040315e85:	f6 05 d2 31 15 00 10 	testb  $0x10,0x1531d2(%rip)        # ffff82d04046905e <boot_cpu_data+0x5e>
ffff82d040315e8c:	0f 85 2e ff ff ff    	jne    ffff82d040315dc0 <get_page_from_l1e+0x190>
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:1026
ffff82d040315e92:	81 e5 9a 00 00 00    	and    $0x9a,%ebp
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:1025 (discriminator 1)
ffff82d040315e98:	83 fd 0a             	cmp    $0xa,%ebp
ffff82d040315e9b:	0f 85 1f ff ff ff    	jne    ffff82d040315dc0 <get_page_from_l1e+0x190>
set_bit():
/usr/src/xen-4.22.0/xen/arch/x86/include/asm/bitops.h:35
ffff82d040315ea1:	b8 37 00 00 00       	mov    $0x37,%eax
ffff82d040315ea6:	f0 41 0f ab 47 10    	lock bts %eax,0x10(%r15)
...
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:3122
ffff82d040314cf0:	48 b8 00 00 00 00 00 	movabs $0x400000000000000,%rax
ffff82d040314cf7:	00 00 04 
ffff82d040314cfa:	48 0b 43 10          	or     0x10(%rbx),%rax
ffff82d040314cfe:	45 31 e4             	xor    %r12d,%r12d
ffff82d040314d01:	48 89 43 10          	mov    %rax,0x10(%rbx)

# logs/01-codegen-xen43.log (xen-syms-4.19.6 release):
/usr/src/xen-4.19.6/xen/arch/x86/mm.c:3123
ffff82d040310250:	48 b8 00 00 00 00 00 	movabs $0x400000000000000,%rax
ffff82d040310257:	00 00 04 
ffff82d04031025a:	48 0b 43 10          	or     0x10(%rbx),%rax
ffff82d04031025e:	31 c9                	xor    %ecx,%ecx
ffff82d040310260:	48 89 43 10          	mov    %rax,0x10(%rbx)

# logs/03-xen44-debug-normal.log (benign l1_disallow_mask check):
[2026-12-22 12:34:44] l1_disallow_mask: wb_rc=0 wc_no_ioperm_rc=-22
(XEN) [   11.352023] /usr/src/xen-4.22.0/xen/arch/x86/mm.c:2170:d3v0 Bad L1 flags 0x8
```
- **Normal-use check:**
  - Stock `test-pv64-example` and `test-hvm64-example` passed on all four hypervisor boots (`xen44` release/debug, `xen43` release/debug), and `test-pv64-xl012n-norm` passed 3/3 on each build (`12/12` runs total), confirming normal `_PAGE_WB` writable L1 PTE updates succeed (`wb_rc=0`) while unprivileged `_PAGE_WC` (`_PAGE_PWT = 0x8`) is rejected with `-EINVAL` (`wc_no_ioperm_rc=-22`) when `!cache_flush_permitted(d)`.
- **Evidence tier:** Source verification + compiled `xen-syms` binary disassembly + read-only bare-metal AMD/Intel environment verification + live benign XTF normal-use/permission check (no live race reproduction claimed).

---

## X44-0112-01 (`xen/arch/x86/mm.c:1952, 1983, 2772` in `r44`, `:1956, 1987, 2773` in `r43`)

LAB X44-0112-01: blocked safety-policy (active 2-vCPU race trigger to hit `BUG_ON` host crash at `mm.c:2814` or falsify `PGT_validated` on an unvalidated L3/L4 page table not generated due to defensive safety policy; source state machine, compiled `xen-syms` codegen across `xen44`/`xen43` release and debug, Qubes vCPU preconditions, and 3x4 benign 2-vCPU PV64 L3[0,511] pin/unpin normal-use runs verified)

- **Where it ran:**
  - `XL-012N-r44` (`xen44` release & debug) and `XL-012N-r43` (`xen43` release & debug) on `xenlab` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`), with read-only Qubes OS 4.3.2 package reference on `amd1bm` / `perf2bm`.
- **Versions:**
  - Same `XL-012N-r44` (`Xen 4.22.0` release `1732212c...` & debug `55fd4b7a...`) and `XL-012N-r43` (`Xen 4.19.6` release `01977369...` & debug `5ad638fc...`) builds as above (`logs/02-xen44-release-normal.log` through `logs/05-xen43-debug-normal.log`).
- **KSM state:**
  - `0` on `xenlab` host (`mem_merge=off`), `XL-012N-r44` dom0, `XL-012N-r43` dom0, `amd1bm`, and `perf2bm`.
- **Commands:**
```bash
ssh aws 'bash /srv/qubes-lab/runs/completion-20261212/XL-012N/scripts/run_checks.sh'
```
- **Verified preconditions and compiled codegen (`logs/01-codegen-xen44.log`, `logs/01-codegen-xen43.log`):**
  1. **Boundary omission at `i == 511` (`0x1ff`) in `demote_l3_table()` and `demote_l4_table()`:**
     - When a partial L3 or L4 enters `demote_l{3,4}_table()` with `nr_validated_ptes == 511` and `partial_flags == PTF_partial_set`, `i` starts at `511 - 0 = 511`.
     - In `xen-syms-4.22.0` (`devalidate_page` inlining `demote_l3_table` at `ffff82d040313ed0` and `demote_l4_table` at `ffff82d040313efd`) and `xen-syms-4.19.6` (`ffff82d04030f670` and `ffff82d04030f69e`), GCC emits `cmp $0x1fe, %r14d; ja ...` (`i > 510`). When `put_page_from_l{3,4}e(plNe[511], ..., PTF_partial_set)` returns `-EINTR` (`0xfffffffc`, from `_put_page_type:2889-2890` after a failed `cmpxchg` at `:2837-2839` with `hypercall_preempt_check()` pending), `i == 0x1ff` skips the `-ERESTART` conversion and returns `-EINTR` directly to `_put_final_page_type()`.
  2. **Unconditional `|= PGT_validated` on `-EINTR` and loss of `old_guest_table_partial`:**
     - In `_put_page_type()` (inlining `_put_final_page_type` at `ffff82d040314206..429d` on `xen44` and `mm.c:2773` on `xen43`), `cmp $0xfffffffc,%eax; je` branches directly to `movabs $0x400000000000000,%rax; or 0x10(%rbp),%rax` (`page->u.inuse.type_info |= PGT_validated`), even when `x` entered `_put_page_type` with `PGT_partial` (and in debug builds `ASSERT((page->u.inuse.type_info & (PGT_count_mask|PGT_validated|PGT_partial)) == 1)` does not fire because `lock cmpxchg` at `:2837` already cleared `PGT_partial`).
     - In `put_old_guest_table()` (`ffff82d040316659..66b6` on `xen44`), `cmp $0xffffffab,%eax; sete %al; ...; mov %al,0x9e0(%rbx)` sets `v->arch.old_guest_table_partial = 0` whenever `_put_page_type()` returns `-EINTR`, so the next continuation calls `_put_page_type()` without `PTF_partial_set`.
  3. **Qubes OS default reachability:** default Qubes PV64 stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`) and cannot self-contend on `cmpxchg`; multi-vCPU PV64 guests (`virt_mode=pv`, 2 vCPUs by default) satisfy the 2-vCPU precondition.
  4. **Conceptual remediation direction (no fix code written):** widen `i < L{2,3,4}_PAGETABLE_ENTRIES - 1` in `demote_l{2,3,4}_table()` to `(i < L{2,3,4}_PAGETABLE_ENTRIES - 1 || (partial_flags & PTF_partial_set))`, and guard `_put_final_page_type()` / `put_old_guest_table()` so `-EINTR` on an incoming `PGT_partial` table restores `PGT_partial` (with `get_page_light()`) rather than setting `PGT_validated`.
- **Decisive lines, verbatim:**
```text
# logs/01-codegen-xen44.log (xen-syms-4.22.0 release):
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:1952
ffff82d040313ed0:	83 fb fc             	cmp    $0xfffffffc,%ebx
ffff82d040313ed3:	75 1c                	jne    ffff82d040313ef1 <devalidate_page+0x5d1>
ffff82d040313ed5:	41 81 fe fe 01 00 00 	cmp    $0x1fe,%r14d
ffff82d040313edc:	77 13                	ja     ffff82d040313ef1 <devalidate_page+0x5d1>
...
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:2767
ffff82d040314206:	83 f8 fc             	cmp    $0xfffffffc,%eax
ffff82d040314209:	0f 84 84 00 00 00    	je     ffff82d040314293 <_put_page_type+0x303>
...
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:2772
ffff82d040314293:	48 b8 00 00 00 00 00 	movabs $0x400000000000000,%rax
ffff82d04031429a:	00 00 04 
ffff82d04031429d:	48 0b 45 10          	or     0x10(%rbp),%rax

# logs/01-codegen-xen43.log (xen-syms-4.19.6 release):
/usr/src/xen-4.19.6/xen/arch/x86/mm.c:1956
ffff82d04030f670:	83 fb fc             	cmp    $0xfffffffc,%ebx
ffff82d04030f673:	75 1d                	jne    ffff82d04030f692 <devalidate_page+0x522>
ffff82d04030f675:	41 81 fe fe 01 00 00 	cmp    $0x1fe,%r14d
ffff82d04030f67c:	77 14                	ja     ffff82d04030f692 <devalidate_page+0x522>

# logs/02-xen44-release-normal.log & logs/03-xen44-debug-normal.log (2-vCPU PV64 normal-use):
[2026-12-22 12:34:44] vcpu_is_up: v0=1 v1=0 v2=-2
[2026-12-22 12:34:44] normal_l3_pin_unpin: mfn_l3=0x27db13 mfn_l2_0=0x27db12 mfn_l2_511=0x27db11 pin_rc=0(done=1) unpin_rc=0(done=1) restore=0
[2026-12-22 12:34:44] Test result: SUCCESS
```
- **Normal-use check:**
  - `test-pv64-xl012n-norm` (`vcpus=2`) passed 3/3 on `xen44` release, 3/3 on `xen44` debug, 3/3 on `xen43` release, and 3/3 on `xen43` debug (`12/12` runs), verifying 2-vCPU PV64 domain setup (`v0=1 v1=0 v2=-2`) and clean `MMUEXT_PIN_L3_TABLE` / `MMUEXT_UNPIN_TABLE` with a valid L2 child at slot `511`.
- **Evidence tier:** Source verification + compiled `xen-syms` binary disassembly + live benign 2-vCPU PV64 normal-use check (no live crash or validation-bypass PoC run).

---

## X44-0112-02 (`xen/arch/x86/mm.c:1588, 1604, 1795` in `r44`, `:1592, 1608, 1799` in `r43`)

LAB X44-0112-02: blocked safety-policy (active hypercall-preemption PoC to permanently leak Xen general page references and leave unfreeable zombie domains not generated due to defensive safety policy; source state machine, compiled `xen-syms` codegen across `xen44`/`xen43` release and debug, and 3x4 benign PV64 slot-0 L3 pin/unpin + clean `xl list` teardown runs verified)

- **Where it ran:**
  - `XL-012N-r44` (`xen44` release & debug) and `XL-012N-r43` (`xen43` release & debug) on `xenlab` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`).
- **Versions:**
  - Same `XL-012N-r44` (`Xen 4.22.0` release `1732212c...` & debug `55fd4b7a...`) and `XL-012N-r43` (`Xen 4.19.6` release `01977369...` & debug `5ad638fc...`) builds (`logs/02-xen44-release-normal.log` through `logs/05-xen43-debug-normal.log`).
- **KSM state:**
  - `0` on `xenlab` host (`mem_merge=off`), `XL-012N-r44` dom0, and `XL-012N-r43` dom0.
- **Commands:**
```bash
ssh aws 'bash /srv/qubes-lab/runs/completion-20261212/XL-012N/scripts/run_checks.sh'
```
- **Verified preconditions and compiled codegen (`logs/01-codegen-xen44.log`, `logs/01-codegen-xen43.log`):**
  1. **Tail-call retention of general reference in `get_page_and_type_from_mfn()` when `PTF_partial_set` (`0x1`) is set:**
     - In `xen-syms-4.22.0` (`ffff82d0403160e3..61a8`) and `xen-syms-4.19.6`, `test $0x1, %r13b; jne ...` tests `flags & PTF_partial_set` on entry and tail-jumps (`jmp _get_page_type`) directly to `_get_page_type()`, skipping `get_page_from_mfn()` before the call and skipping `put_page()` on every error return (`-EINVAL`, `-EINTR`, `-ERESTART`).
  2. **Slot-0 (`i == 0`) guard omission in `promote_l3_table()` and `promote_l4_table()`:**
     - In `xen-syms-4.22.0` (`_get_page_type` inlining `promote_l3_table` at `ffff82d04031547f`, `ffff82d040315533` and `promote_l4_table` at `ffff82d04031589f`, `ffff82d040315b9a`) and `xen-syms-4.19.6` (`ffff82d0403111c8`), GCC compiles `if ( i )` as `test %r13d,%r13d` (`%r12d` on `xen43`). When promotion resumes at `i == 0` carrying `partial_flags == PTF_partial_set` and `_get_page_type(child)` returns `-EINVAL` (or `-EINTR`), `i == 0` skips saving `page->partial_flags` and skips setting `current->arch.old_guest_table = page`.
     - Control then reaches `validate_page()` (`ffff82d040314c8e..4c9b` on `-EINVAL`, `ffff82d040314f6d..4f7d` on `-EINTR`), which sees `page != current->arch.old_guest_table` and writes `movq $0x0, 0x10(%rbx)` (`page->u.inuse.type_info = 0`, or clears `PGT_count_mask` without `PGT_partial`), permanently orphaning the general reference held on the slot-0 child page.
  3. **Conceptual remediation direction (no fix code written):** replace `if ( i )` with `if ( i || partial_flags )` (and `else if ( rc == -EINTR && (i || partial_flags) )`) in `promote_l3_table()`, `promote_l4_table()`, and `promote_l2_table()` so a carried `PTF_partial_set` reference at slot `0` is recorded on `old_guest_table` (or converted to `-ERESTART`) for cleanup by `put_old_guest_table()`.
- **Decisive lines, verbatim:**
```text
# logs/01-codegen-xen44.log (xen-syms-4.22.0 release):
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:1065 (discriminator 1)
ffff82d0403160e3:	41 f6 c5 01          	test   $0x1,%r13b
ffff82d0403160e7:	0f 85 a3 00 00 00    	jne    ffff82d040316190 <get_page_and_type_from_mfn+0x100>
...
ffff82d0403161a8:	e9 93 e5 ff ff       	jmp    ffff82d040314740 <_get_page_type>
...
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:1604
ffff82d040315533:	45 85 ed             	test   %r13d,%r13d
ffff82d040315536:	0f 85 bd 04 00 00    	jne    ffff82d0403159f9 <_get_page_type+0x12b9>
...
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:2665 (discriminator 1)
ffff82d040314c8a:	48 8b 40 c9          	mov    -0x37(%rax),%rax
ffff82d040314c8e:	48 3b 98 d0 09 00 00 	cmp    0x9d0(%rax),%rbx
ffff82d040314c95:	0f 84 0c 02 00 00    	je     ffff82d040314ea7 <_get_page_type+0x767>
/usr/src/xen-4.22.0/xen/arch/x86/mm.c:2667
ffff82d040314c9b:	48 c7 43 10 00 00 00 	movq   $0x0,0x10(%rbx)
ffff82d040314ca2:	00 

# logs/05-xen43-debug-normal.log (normal L3[0,511] pin/unpin + clean xl list teardown):
[2026-12-22 12:35:29] normal_l3_pin_unpin: mfn_l3=0x27db13 mfn_l2_0=0x27db12 mfn_l2_511=0x27db11 pin_rc=0(done=1) unpin_rc=0(done=1) restore=0
[2026-12-22 12:35:29] Test result: SUCCESS
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  2048     4     r-----       8.1
```
- **Normal-use check:**
  - Across all 12 runs (`3` runs each on `xen44` release, `xen44` debug, `xen43` release, and `xen43` debug), `test-pv64-xl012n-norm` pinned and unpinned an L3 table with valid L2 children at slots `0` and `511` (`pin_rc=0(done=1) unpin_rc=0(done=1) restore=0`) and exited cleanly; `xl list` after every run showed only `Domain-0` with zero dying/zombie domains.
- **Evidence tier:** Source verification + compiled `xen-syms` binary disassembly + live benign PV64 normal-use and clean domain-teardown check (no live page-reference leak / zombie-domain DoS PoC run).
