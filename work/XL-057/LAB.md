# XL-057 lab results: X44-0137-02, X44-0138-04

## Overview

- `X44-0137-02` (`xen/include/xen/mm.h:606`, `accumulate_tlbflush()` called from `populate_physmap()` at `xen/common/memory.c:402` in `r44`, `:288` in `r43`; duplicate view of `X44-0134-01`, previously verified from `page_alloc.c` in `R/XL-014/LAB.md`): **reproduced** 3/3 on both `xen44` (`r44`, Xen 4.22.0-1 release) and `xen43` (`r43`, Xen 4.19.6-9 release) via read-only hypervisor diagnostic counters, benign PV64 ballooning (`XENMEM_decrease_reservation`), and binary disassembly of `xen-syms` and shipped `xen-hypervisor-4.19.6-9.fc41.x86_64`. Across all `557,056` deferred `populate_physmap()` page allocations per tree (`172` calls on `xen44` with `489,704` pages entering `alloc_heap_pages()` with `u.free.need_tlbflush == 1`; `173` calls on `xen43` with `489,933` pages entering with `u.free.need_tlbflush == 1`), `init_free_page_fields()` cleared `u.free.need_tlbflush` to `0` (`post_init_need=0`), all `557,056` calls to `accumulate_tlbflush()` observed `page[j].u.free.need_tlbflush == 0` (`accum_arg_need=0`, `accum_set_need=0`), and `populate_physmap()` called `filtered_flush_tlb_mask()` `0` times (`pop_def_flushes=0`).
- `X44-0138-04` (`xen/arch/x86/hvm/dm.c:307` in `r44`, `:306` in `r43`, `inject_event()` indexing `d->vcpu[data->vcpuid]` without `domain_vcpu()` or `array_index_nospec()`): **blocked** (`safety-policy`) on the microarchitectural Spectre v1 hypervisor-heap cache-timing measurement required by `R/XV-015S/VERIFY.md`, while confirming every static, binary, and architectural precondition:
  1. Disassembly (`objdump -d`) across all five checked hypervisor binaries (`xen-syms-4.22.0`, `xen-syms-4.22.0~debug`, `xen-syms-4.19.6`, `xen-syms-4.19.6~debug`, and shipped Fedora 41 GCC 14.3.1 `/boot/xen-4.19.6.gz` on bare-metal Qubes OS 4.3.2 `perf2bm` and `amd1bm`) confirms that `dm_op()` inlines `inject_event()` with a plain conditional branch (`cmp 0x4(%r12),%eax; jae` on `r44`, `cmp 0x4(%r13),%eax; jae` on `r43`), no `sbb`/`and` `array_index_nospec` mask, and no `lfence` before loading `mov (%rdx,%rax,8),%rdx` (`d->vcpu[data->vcpuid]`) and dereferencing `lock cmpxchg %cx,0x998(%rdx)` (`0x9e8(%rdx)` on `r43`). By contrast, `op.op` (`dm.c:382`) and `memtype` (`dm.c:243`) in the same `dm_op()` function emit `cmp; sbb %rdx,%rdx; and %edx,%eax`.
  2. Live XTF tests (`test-pv64-xl057-dmop` + `test-hvm64-xl057-dmop`) passed 3/3 on all four builds (`xen44` release, `xen44` debug, `xen43` release, `xen43` debug — `12/12` runs), verifying self-call rejection (`-ESRCH`), unlinked PV64 rejection (`-EPERM`), target-linked PV64 stubdom reachability (`xc_domain_set_target`), architectural `-EINVAL` (`-22`) across 6 out-of-bounds 32-bit `vcpuid` values (`1..0xffffffff`), `cmpxchg` state transition (`0` then `-EBUSY`), and live `#BP` delivery to the HVM64 guest.

No fix code was written, nothing was queued in `JUDGE-QUEUE`, and all `xenlab` VMs started by this lane (`XL-057-r44`, `XL-057-r43`) were stopped and their overlays deleted.

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Nested KVM lab host (`aws`) | `hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, KSM `/sys/kernel/mm/ksm/run = 0` (`logs/00-host-and-boot.log`) |
| Shared `xenlab` kit | `/srv/qubes-lab/xenlab` (`mem-merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`, no IOMMU), Debian 13.8 PV64 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65` (`rpm -q xen-hypervisor` is N/A on Debian kit dom0) |
| `XL-057-r44` (`xen44`) | Image `xen44` (`sha512` `78fc8a0fd36dd1ab...bab0e159f3`), built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). Stock release `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd` (`dom0_boot_id=1cc53e24-274e-4033-bc51-497db3178d98`, KSM `0`); stock debug `build_id=55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5` (`dom0_boot_id=ea15da65-9230-40f2-a7db-61cf2d1a7c3e`, KSM `0`); read-only instrumented release `build_id=7589ace32df40b2b2e72b50ec7e293a745a2ee9d` (`dom0_boot_id=0fb31176-83e9-4993-a5f6-b165ccd0f652`, KSM `0`). |
| `XL-057-r43` (`xen43`) | Image `xen43` (`sha512` `6cc2b0cfaabb7ea9...8e06e29305c907bd`), built from `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). Stock release `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2` (`dom0_boot_id=b97715ab-7ec2-4b68-995d-58b35815f007`, KSM `0`); stock debug `build_id=5ad638fc94337b900b63772a1e8d43bb559474b1` (`dom0_boot_id=2d150278-3b60-4c37-a796-b56d671753f1`, KSM `0`); read-only instrumented release `build_id=42d3ecee1dbf17bef29440e8577f53bd9d761c7f` (`dom0_boot_id=9d5e4011-d432-439c-bd51-d7d10d23e1db`, KSM `0`). |
| Bare-metal Qubes OS 4.3.2 read-only checks | `perf2bm` (`hostname=dom0`, `boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM `0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id=893686539984cf2275dd415f89754cb2c87dede0`, `/boot/xen-4.19.6.gz` `sha256` `c18b4fe5c373c12bc597d1bab92a26170dd65b08c8724564aa6c980748c07524`) and `amd1bm` (`hostname=amd1bm`, `boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, KSM `0`, same `xen-hypervisor-4.19.6-9.fc41.x86_64` RPM and `/boot/xen-4.19.6.gz` `sha256`). Read-only queries only; no bare-metal lock or state touched (`logs/01-baremetal-readonly.log`). |
| Kit differences vs Qubes OS | Xen runs nested under KVM on `aws` (no IOMMU, noisy nested cache/timing behavior); dom0 is Debian 13 with `xl`/`libxl` rather than Qubes Fedora dom0 with `libvirt`/`qubesd`; HVM device models in `xenlab` run in dom0 rather than stubdomains (for `X44-0138-04`, our test explicitly created a separate PV64 XTF domain linked via `xc_domain_set_target()` so the hypercall entered `do_dm_op` -> `dm_op` -> `inject_event` from an unprivileged PV64 device-model domain just like a Qubes stubdomain); and `xenlab` compiles with Debian GCC 14.2.0 rather than Fedora GCC 14.3.1 (cross-checked directly against the Fedora 41 GCC 14.3.1 `/boot/xen-4.19.6.gz` binary on `perf2bm` and `amd1bm`). |

---

## X44-0137-02 (`xen/include/xen/mm.h:606`, `accumulate_tlbflush` in `populate_physmap`)

LAB X44-0137-02: reproduced

- **Where it ran:**
  - Stock binary disassembly: `XL-057-r44` (`/usr/lib/debug/xen-syms-4.22.0{,~debug}`, `logs/01-codegen-xen44.log`), `XL-057-r43` (`/usr/lib/debug/xen-syms-4.19.6{,~debug}`, `logs/01-codegen-xen43.log`), and read-only decompressed `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`) on bare-metal Qubes OS 4.3.2 `perf2bm` (`logs/01-baremetal-readonly.log`).
  - Live instrumented hypervisor + XTF runs on `aws` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`):
    - `XL-057-r44` (`xen44` release with read-only counter patch `scripts/x44-0137-02/xl057-tlb-diag-r44.patch`, `dom0_boot_id=0fb31176-83e9-4993-a5f6-b165ccd0f652`, `logs/03-x44-0137-02-xen44-release-live.log`).
    - `XL-057-r43` (`xen43` release with read-only counter patch `scripts/x44-0137-02/xl057-tlb-diag-r43.patch`, `dom0_boot_id=9d5e4011-d432-439c-bd51-d7d10d23e1db`, `logs/03-x44-0137-02-xen43-release-live.log`).
- **Versions:**
  - `XL-057-r44`: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, stock `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`, instrumented `build_id=7589ace32df40b2b2e72b50ec7e293a745a2ee9d` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - `XL-057-r43`: `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, stock `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2`, instrumented `build_id=42d3ecee1dbf17bef29440e8577f53bd9d761c7f` (`rpm -q xen-hypervisor`: N/A on Debian `xenlab` dom0).
  - Bare-metal Qubes OS 4.3.2 (`perf2bm`, `amd1bm`, read-only): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64`, `Xen version 4.19.6`, `gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id=893686539984cf2275dd415f89754cb2c87dede0`.
- **KSM state:**
  - `aws` `/sys/kernel/mm/ksm/run = 0`, `xenlab` QEMU `mem_merge=off`, `XL-057-r44` dom0 `/sys/kernel/mm/ksm/run = 0`, `XL-057-r43` dom0 `/sys/kernel/mm/ksm/run = 0`, `perf2bm` and `amd1bm` `/sys/kernel/mm/ksm/run = 0`.
- **What the test showed (and cross-reference to duplicate `X44-0134-01` in `R/XL-014/LAB.md`):**
  1. In both `r44` and `r43` (and shipped `/boot/xen-4.19.6.gz` at file offset `0x32bd3..0x32c22`), when `!d->creation_finished`, `populate_physmap()` sets `MEMF_no_tlbflush` (`0x40`). Inside `alloc_heap_pages()`, `test %r10d,%r10d; jne` (`r44` `ffff82d04023605f`) / `test %r8d,%r8d; jne` (`r43` `ffff82d040232b4f`) skips reading `0x14(%rax)` (`pg[i].u.free.need_tlbflush`) and jumps straight to `movq $0x0,0x10(%rax)` (`init_free_page_fields()`, zeroing bytes `0x10..0x17` of `struct page_info`, including `u.free.need_tlbflush` at offset `0x14`). When `populate_physmap()` then calls `accumulate_tlbflush()` (`xen/include/xen/mm.h:606`, reading `movzbl 0x14(%rax)` at `do_memory_op` `ffff82d04023334b` on `r44` and `populate_physmap` `ffff82d04022d193` on `r43`), `page[j].u.free.need_tlbflush` is unconditionally `0`.
  2. Live on `XL-057-r44` (`xen44` release, 3/3 runs of Scenario 1 stock XTF domain builds + 3/3 runs of Scenario 2 pinned PV64 `xl057-balloon` on pCPU 1 freeing 512 unmapped pages `0x27db0c..0x27d90b` via `XENMEM_decrease_reservation` while dom0 concurrently created `test-hvm64-example` and `test-pv64-example` + Scenario 3 unpinned Credit2 variation):
     - `172` deferred `populate_physmap()` calls allocated `557,056` pages (`noflush_pages=557056`), of which `489,704` entered `alloc_heap_pages()` with `u.free.need_tlbflush == 1` (`pre_init_need=489704`).
     - After `init_free_page_fields()`, `0` pages had `u.free.need_tlbflush == 1` (`post_init_need=0`).
     - All `557,056` calls to `accumulate_tlbflush()` (`mm.h:606`) saw `page[j].u.free.need_tlbflush == 0` (`accum_arg_need=0`, `accum_set_need=0`), and `populate_physmap()` executed `filtered_flush_tlb_mask()` `0` times (`pop_def_flushes=0`).
  3. Live on `XL-057-r43` (`xen43` release, same 3/3 Scenario 1 + 3/3 Scenario 2 + Scenario 3 runs):
     - `173` deferred `populate_physmap()` calls allocated `557,056` pages (`noflush_pages=557056`), of which `489,933` entered `alloc_heap_pages()` with `u.free.need_tlbflush == 1` (`pre_init_need=489933`).
     - After `init_free_page_fields()`, `post_init_need=0`; all `557,056` calls to `accumulate_tlbflush()` saw `accum_arg_need=0` and `accum_set_need=0`, and `pop_def_flushes=0`.
  4. Note on allocator order interaction during Scenario 2: because `xl057-balloon` freed 512 unaligned order-0 pages (`0x27db0c..0x27d90b`), the initial order-0 `alloc_domheap_pages()` calls made during new-domain/HAP setup (which do not set `MEMF_no_tlbflush`) popped the top order-0 pages first and triggered active cross-CPU TLB shootdowns to pCPU 1 (`norm_flushes_active` rose `0 -> 3 -> 7 -> 12` on `xen44` and `0 -> 3 -> 7 -> 11` on `xen43`) before `libxl` allocated 2 MiB order-9 superpage extents in `populate_physmap()`. Companion lane `XL-014` (`R/XL-014/LAB.md`, testing duplicate lead `X44-0134-01`) additionally exercised order-0 `populate_physmap()` extents (`order=0 pages=8`) hitting the PV64-freed MFNs prior to any normal-path flush, showing `filter_mask=0x2` (`noflush_pre_pending=45` per run on `xen44`, `21` per run on `xen43`) with `0` flushes performed. Live `xl dmesg` on `xen44`, `xen43`, `perf2bm`, and `amd1bm` also confirms `XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)` (on `amd1bm` Zen 5: `Dom0 disabled, DomU disabled`), so PV64 hypercall entry/exit does not flush guest TLB entries.
  5. Plain-language fix description for a Claude writer lane (no fix code written here): backport upstream XSA-511 commit `ed7e656e6c18` (`stable-4.22` `7c95e794d9`, `stable-4.19` `6dd278418c`), which removes `MEMF_no_tlbflush` from `xen/include/xen/mm.h` and `populate_physmap()` in `xen/common/memory.c` so `alloc_heap_pages()` unconditionally runs `accumulate_tlbflush()` before `init_free_page_fields()` (and flushes before scrubbing).
- **Commands (reproduction and how another lane tests a fix against it):**
```bash
# On aws (/srv/qubes-lab/runs/completion-20261212/XL-057):
R=/srv/qubes-lab/runs/completion-20261212/XL-057
xenlab start XL-057-fixcheck xen44 release   # or: xen43 release

# 1. Pre-fix reproduction with read-only diagnostic counters (for post-fix testing with XSA-511,
#    adapt or inspect alloc_heap_pages() / populate_physmap(): MEMF_no_tlbflush is removed so all
#    domain-creation pages go through norm_pages / norm_flushes before init_free_page_fields(),
#    or if testing a minimal ordering fix that keeps MEMF_no_tlbflush, accum_arg_need == pre_init_need
#    and pop_def_flushes > 0):
xenlab copy XL-057-fixcheck "$R/scripts/x44-0137-02" /root/x44-0137-02
xenlab ssh XL-057-fixcheck 'set -euo pipefail
  cd /usr/src/xen-4.22.0
  patch -p1 --fuzz=0 < /root/x44-0137-02/xl057-tlb-diag-r44.patch
  make -C xen O=/usr/src/xen-build/release -j4
  cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz
  cp /usr/src/xen-build/release/xen-syms /usr/lib/debug/xen-syms-4.22.0
  cp /usr/src/xen-build/release/xen-syms.map /usr/lib/debug/xen-syms-4.22.0.map
' < /dev/null
xenlab reboot XL-057-fixcheck release
xenlab ssh XL-057-fixcheck "bash /root/x44-0137-02/run-x44-0137-02.sh" < /dev/null
xenlab stop XL-057-fixcheck
```
- **Decisive lines, verbatim:**

Stock `xen-syms-4.22.0` (`logs/01-codegen-xen44.log`) and shipped Qubes OS 4.3.2 `/boot/xen-4.19.6.gz` (`logs/01-baremetal-readonly.log`):
```text
# xen-syms-4.22.0 alloc_heap_pages + inlined populate_physmap (do_memory_op):
ffff82d040236023:	48 c7 40 10 00 00 00 00 	movq   $0x0,0x10(%rax)
...
ffff82d04023605f:	45 85 d2             	test   %r10d,%r10d
ffff82d040236062:	75 bc                	jne    ffff82d040236020 <alloc_heap_pages+0x2e0>
ffff82d040236064:	0f b6 50 14          	movzbl 0x14(%rax),%edx
...
ffff82d04023334b:	44 0f b6 48 14       	movzbl 0x14(%rax),%r9d
ffff82d040233350:	45 84 c9             	test   %r9b,%r9b
ffff82d040233353:	74 70                	je     ffff82d0402333c5 <do_memory_op+0x2d45>

# Shipped perf2bm /boot/xen-4.19.6.gz (xen-hypervisor-4.19.6-9.fc41.x86_64) at offset 0x32bd3:
   32bd3:	48 c7 40 10 00 00 00 00 	movq   $0x0,0x10(%rax)
...
   32c0f:	45 85 c0             	test   %r8d,%r8d
   32c12:	75 bc                	jne    0x32bd0
   32c14:	0f b6 50 14          	movzbl 0x14(%rax),%edx
```

Live `xen44` (`r44`, Xen 4.22.0 release, `logs/03-x44-0137-02-xen44-release-live.log`):
```text
[2026-12-22 06:16:55] XL057-PV-BALLOON: decrease_reservation nr=512 rc=512 first_mfn=0x27db0c last_mfn=0x27d90b
[2026-12-22 06:16:56] XL057-PV-BALLOON: post_creation_populate_physmap nr=32 rc=32
[2026-12-22 06:16:56] Success: PV64 balloon and post-creation populate_physmap completedTest result: SUCCESS
(XEN) [   10.246233] XL057_SUMMARY: noflush_pages=0 pre_init_need=0 pre_init_pending=0 post_init_need=0 | accum_calls=0 accum_arg_need=0 accum_set_need=0 pop_def_calls=0 pop_def_flushes=0 | norm_pages=536188 norm_pre_need=0 norm_flushes=0 norm_flushes_active=0 pop_norm_calls=0
(XEN) [   12.453281] XL057_SUMMARY: noflush_pages=196608 pre_init_need=163082 pre_init_pending=0 post_init_need=0 | accum_calls=196608 accum_arg_need=0 accum_set_need=0 pop_def_calls=69 pop_def_flushes=0 | norm_pages=537683 norm_pre_need=277 norm_flushes=271 norm_flushes_active=0 pop_norm_calls=0
(XEN) [   13.924547] XL057_SUMMARY: noflush_pages=294912 pre_init_need=228100 pre_init_pending=0 post_init_need=0 | accum_calls=294912 accum_arg_need=0 accum_set_need=0 pop_def_calls=95 pop_def_flushes=0 | norm_pages=538262 norm_pre_need=477 norm_flushes=468 norm_flushes_active=3 pop_norm_calls=1
(XEN) [   15.387033] XL057_SUMMARY: noflush_pages=393216 pre_init_need=326228 pre_init_pending=0 post_init_need=0 | accum_calls=393216 accum_arg_need=0 accum_set_need=0 pop_def_calls=122 pop_def_flushes=0 | norm_pages=538841 norm_pre_need=694 norm_flushes=682 norm_flushes_active=7 pop_norm_calls=2
(XEN) [   16.850834] XL057_SUMMARY: noflush_pages=491520 pre_init_need=424356 pre_init_pending=0 post_init_need=0 | accum_calls=491520 accum_arg_need=0 accum_set_need=0 pop_def_calls=148 pop_def_flushes=0 | norm_pages=539417 norm_pre_need=911 norm_flushes=896 norm_flushes_active=12 pop_norm_calls=3
(XEN) [   18.319735] XL057_SUMMARY: noflush_pages=557056 pre_init_need=489704 pre_init_pending=0 post_init_need=0 | accum_calls=557056 accum_arg_need=0 accum_set_need=0 pop_def_calls=172 pop_def_flushes=0 | norm_pages=539946 norm_pre_need=1139 norm_flushes=1121 norm_flushes_active=12 pop_norm_calls=4
```

Live `xen43` (`r43`, Xen 4.19.6 release, `logs/03-x44-0137-02-xen43-release-live.log`):
```text
(XEN) [   10.309146] XL057_SUMMARY: noflush_pages=0 pre_init_need=0 pre_init_pending=0 post_init_need=0 | accum_calls=0 accum_arg_need=0 accum_set_need=0 pop_def_calls=0 pop_def_flushes=0 | norm_pages=536166 norm_pre_need=0 norm_flushes=0 norm_flushes_active=0 pop_norm_calls=0
(XEN) [   11.780797] XL057_SUMMARY: noflush_pages=196608 pre_init_need=163193 pre_init_pending=0 post_init_need=0 | accum_calls=196608 accum_arg_need=0 accum_set_need=0 pop_def_calls=72 pop_def_flushes=0 | norm_pages=537648 norm_pre_need=144 norm_flushes=124 norm_flushes_active=0 pop_norm_calls=0
(XEN) [   13.258216] XL057_SUMMARY: noflush_pages=294912 pre_init_need=228236 pre_init_pending=0 post_init_need=0 | accum_calls=294912 accum_arg_need=0 accum_set_need=0 pop_def_calls=96 pop_def_flushes=0 | norm_pages=538222 norm_pre_need=318 norm_flushes=297 norm_flushes_active=3 pop_norm_calls=1
(XEN) [   14.726493] XL057_SUMMARY: noflush_pages=393216 pre_init_need=326391 pre_init_pending=0 post_init_need=0 | accum_calls=393216 accum_arg_need=0 accum_set_need=0 pop_def_calls=123 pop_def_flushes=0 | norm_pages=538795 norm_pre_need=508 norm_flushes=486 norm_flushes_active=7 pop_norm_calls=2
(XEN) [   16.195916] XL057_SUMMARY: noflush_pages=491520 pre_init_need=424546 pre_init_pending=0 post_init_need=0 | accum_calls=491520 accum_arg_need=0 accum_set_need=0 pop_def_calls=148 pop_def_flushes=0 | norm_pages=539368 norm_pre_need=698 norm_flushes=675 norm_flushes_active=11 pop_norm_calls=3
(XEN) [   17.667712] XL057_SUMMARY: noflush_pages=557056 pre_init_need=489933 pre_init_pending=0 post_init_need=0 | accum_calls=557056 accum_arg_need=0 accum_set_need=0 pop_def_calls=173 pop_def_flushes=0 | norm_pages=539892 norm_pre_need=886 norm_flushes=862 norm_flushes_active=11 pop_norm_calls=4
```
- **Normal-use check:**
  - Unmodified upstream `test-pv64-example` (6/6 runs per tree) and `test-hvm64-example` (7/7 runs per tree) plus `test-pv64-xl057-balloon` (4/4 runs per tree) passed `Test result: SUCCESS` on both `XL-057-r44` and `XL-057-r43`.
  - On the same booted hypervisors, post-creation `XENMEM_populate_physmap` calls (`d->creation_finished == 1`, `pop_norm_calls=4` per tree, 32 pages/call) and other non-`MEMF_no_tlbflush` allocations preserved `u.free.need_tlbflush == 1` in `alloc_heap_pages()` (`norm_pre_need=1139` on `xen44`, `886` on `xen43`) and invoked `filtered_flush_tlb_mask()` (`norm_flushes=1121`, `norm_flushes_active=12` on `xen44`; `norm_flushes=862`, `norm_flushes_active=11` on `xen43`), proving the flush mechanism works normally whenever `MEMF_no_tlbflush` is absent.
- **Evidence tier:**
  - Live pre-fix instrumented hypervisor counter verification (`xen44` release and `xen43` release, KSM off) + benign PV64 `XENMEM_decrease_reservation` / `XENMEM_populate_physmap` XTF test (`3/3` runs per scenario on both trees) + binary disassembly (`objdump`) of `xen-syms-4.22.0{,~debug}`, `xen-syms-4.19.6{,~debug}`, and shipped `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`).
  - Active cross-domain stale-TLB victim-memory read/write exploit guest: **not executed** (omitted under defensive-only audit rules; see also `R/XL-014/LAB.md` for duplicate lead `X44-0134-01`).

---

## X44-0138-04 (`xen/arch/x86/hvm/dm.c:307` in `r44`, `:306` in `r43`, `inject_event`)

LAB X44-0138-04: blocked safety-policy (active Spectre v1 hypervisor-heap cache-timing probe omitted under defensive-only rules; unmasked d->vcpu[data->vcpuid] load and dependent lock cmpxchg confirmed in r44/r43 xen-syms and shipped xen-4.19.6-9.fc41, and live PV64-stubdom -> HVM64 reachability, bounds, and normal-use verified 3/3)

- **Where it ran:**
  - Binary disassembly (`objdump -d`):
    - `XL-057-r44`: `/usr/lib/debug/xen-syms-4.22.0` (`sha256` `6fc1cd7a83a68bb14bdac05372f88306071e2e8a1dda5966fdb2f3b078c1efea`) and `/usr/lib/debug/xen-syms-4.22.0~debug` (`logs/01-codegen-xen44.log`).
    - `XL-057-r43`: `/usr/lib/debug/xen-syms-4.19.6` (`sha256` `7c9f636c42435325f97c80748a0943fb1334723a6b3cff93fd68a354e26392fc`) and `/usr/lib/debug/xen-syms-4.19.6~debug` (`logs/01-codegen-xen43.log`).
    - Bare-metal Qubes OS 4.3.2 `perf2bm` and `amd1bm` (read-only): decompressed `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`, compressed `sha256` `c18b4fe5c373c12bc597d1bab92a26170dd65b08c8724564aa6c980748c07524`, decompressed `sha256` `a5662872a35eee4443f465ffcd60f21c2d4cac9a6020e877f32c78a219685b61`, file offset `0xad842..0xad8a5` in `logs/01-baremetal-readonly.log`).
  - Live unmodified hypervisor XTF runs on `aws` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`):
    - `XL-057-r44` stock `release` (`dom0_boot_id=1cc53e24-274e-4033-bc51-497db3178d98`, `logs/02-x44-0138-04-xen44-release.log`) and stock `debug` (`dom0_boot_id=ea15da65-9230-40f2-a7db-61cf2d1a7c3e`, `logs/02-x44-0138-04-xen44-debug.log`).
    - `XL-057-r43` stock `release` (`dom0_boot_id=b97715ab-7ec2-4b68-995d-58b35815f007`, `logs/02-x44-0138-04-xen43-release.log`) and stock `debug` (`dom0_boot_id=2d150278-3b60-4c37-a796-b56d671753f1`, `logs/02-x44-0138-04-xen43-debug.log`).
- **Versions:**
  - `XL-057-r44` release: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`.
  - `XL-057-r44` debug: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y`, `build_id=55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`.
  - `XL-057-r43` release: `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2`.
  - `XL-057-r43` debug: `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y`, `build_id=5ad638fc94337b900b63772a1e8d43bb559474b1`.
  - Bare-metal Qubes OS 4.3.2 (`perf2bm`, `amd1bm`, read-only): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id=893686539984cf2275dd415f89754cb2c87dede0`.
- **KSM state:**
  - `aws` `/sys/kernel/mm/ksm/run = 0`, `xenlab` QEMU `mem_merge=off`, all four `XL-057-r44` and `XL-057-r43` dom0 boots `/sys/kernel/mm/ksm/run = 0`, `perf2bm` and `amd1bm` `/sys/kernel/mm/ksm/run = 0`.
- **What was verified and why the speculative measurement is blocked:**
  1. **Unmasked speculative array load confirmed in all five binaries:** In `dm_op()`, `op.op = array_index_nospec(op.op, ARRAY_SIZE(op_size))` (`dm.c:382`) emits `cmp $0x15,%rdx; sbb %rdx,%rdx; and %edx,%eax`, and `array_access_nospec(memtype, data->mem_type)` (`dm.c:243`) emits `cmp $0x5,%rdx; sbb %rdx,%rdx; and %edx,%eax`. By contrast, the inlined `inject_event()` case (`XEN_DMOP_inject_event`, `dm.c:307` in `r44`, `:306` in `r43`) loads 32-bit `data->vcpuid` into `%eax`, compares against `d->max_vcpus` (`cmp 0x4(%r12),%eax; jae` on `r44`, `cmp 0x4(%r13),%eax; jae` on `r43`), and immediately executes `mov 0x10(%r12),%rdx; mov (%rdx,%rax,8),%rdx` (`0x8(%r13)` on `r43` and shipped `/boot/xen-4.19.6.gz` at offset `0xad861..0xad865`) with **no `sbb`/`and` index mask and no `lfence`**, followed by `test %rdx,%rdx; je` and `lock cmpxchg %cx,0x998(%rdx)` (`0x9e8(%rdx)` on `r43`). Note that `lock cmpxchg` serializes subsequent loads/stores after the first dependent address access to `0x998(%rdx)` / `0x9e8(%rdx)`.
  2. **Live PV64-stubdom -> HVM64 reachability, XSM gating, and architectural bounds verified 3/3 across 4 builds (`12/12` runs):**
     - HVM64 guest calling `__HYPERVISOR_dm_op` on `DOMID_SELF` is rejected by `rcu_lock_remote_domain_by_id()` with `rc = -3` (`-ESRCH`).
     - Unlinked PV64 domain calling `__HYPERVISOR_dm_op(target, XEN_DMOP_inject_event)` is rejected by `xsm_dm_op(XSM_DM_PRIV, d)` with `rc = -1` (`-EPERM`).
     - After `xc_domain_set_target(stub, target)`, the PV64 stubdomain reaches `dm_op()` -> `inject_event()`: `XEN_DMOP_nr_vcpus` returns `vcpus = 1`, non-zero `pad0`/`pad1` return `-22` (`-EINVAL`), all 6 out-of-bounds 32-bit `vcpuid` values (`1`, `2`, `64`, `0xffff`, `0x80000000`, `0xffffffff`) return `-22` (`-EINVAL`) cleanly without triggering any debug assertion or fault, valid `vcpuid = 0` (`#BP`, vector `3`, `XEN_DMOP_EVENT_hw_exc`) returns `0`, an immediate second call while paused returns `-16` (`-EBUSY`), and unpausing the HVM64 guest delivers `#BP` cleanly (`received injected #BP (vector 3) OK`).
  3. **Why the transient cache-side-channel measurement is `blocked`:** `R/XV-015S/VERIFY.md` notes that `inject_event()` is architecturally correct and that only a microarchitectural measurement under a mispredicted bound check can show whether the speculative dereference at `dm.c:310` produces an observable cache side effect. Generating and running an active Spectre v1 branch-mistraining / `clflush`+`rdtsc` hypervisor-heap cache-timing probe is omitted under defensive-only / model-safety rules (matching `XL-010` `V-010-03` and `XL-011` `X44-0099-01`), so evidence tiers remain strictly distinct.
  4. **Plain-language fix description for a Claude writer lane (no fix code written here):** in `inject_event()` (`xen/arch/x86/hvm/dm.c:307` in `r44`, `:306` in `r43`), replace `if ( data->vcpuid >= d->max_vcpus || !(v = d->vcpu[data->vcpuid]) )` with `v = domain_vcpu(d, data->vcpuid); if ( !v ) return -EINVAL;`, which applies `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1091-1097`).
- **Commands (to verify disassembly and test a `domain_vcpu()` fix on `aws`):**
```bash
R=/srv/qubes-lab/runs/completion-20261212/XL-057
xenlab start XL-057-dmcheck xen44 release   # or: xen44 debug / xen43 release / xen43 debug
xenlab copy XL-057-dmcheck "$R/scripts/inspect_syms.py" /root/inspect_syms.py
xenlab copy XL-057-dmcheck "$R/scripts/x44-0138-04" /root/x44-0138-04

# 1. Inspect dm_op disassembly (after replacing d->vcpu[data->vcpuid] with domain_vcpu(),
#    confirm cmp/sbb/and masking appears between cmp 0x4(%r12),%eax and mov (%rdx,...,8),%rdx):
xenlab ssh XL-057-dmcheck "python3 /root/inspect_syms.py /usr/lib/debug/xen-syms-4.22.0" < /dev/null

# 2. Run 3x live PV64-stubdom -> HVM64 reachability, bounds, and #BP normal-use verification:
xenlab ssh XL-057-dmcheck "bash /root/x44-0138-04/run-x44-0138-04.sh" < /dev/null
xenlab stop XL-057-dmcheck
```
- **Decisive lines, verbatim:**

1. `xen-syms-4.22.0` (`r44` release, `logs/01-codegen-xen44.log`) — `array_index_nospec` present on `op.op` (`ffff82d0402af9b4..af9c2`), absent on `inject_event`'s `d->vcpu[data->vcpuid]` (`ffff82d0402b0143..b0176`):
```text
ffff82d0402af9b2:	89 c2                	mov    %eax,%edx
ffff82d0402af9b4:	48 83 fa 15          	cmp    $0x15,%rdx
ffff82d0402af9b8:	48 19 d2             	sbb    %rdx,%rdx
ffff82d0402af9bb:	4c 8d 3d fe 2c 0c 00 	lea    0xc2cfe(%rip),%r15        # ffff82d0403726c0 <op_size.1>
ffff82d0402af9c2:	21 d0                	and    %edx,%eax
...
ffff82d0402b0143:	8b 44 24 48          	mov    0x48(%rsp),%eax
ffff82d0402b0147:	41 3b 44 24 04       	cmp    0x4(%r12),%eax
ffff82d0402b014c:	0f 83 8b f7 ff ff    	jae    ffff82d0402af8dd <dm_op+0x3d>
ffff82d0402b0152:	49 8b 54 24 10       	mov    0x10(%r12),%rdx
ffff82d0402b0157:	48 8b 14 c2          	mov    (%rdx,%rax,8),%rdx
ffff82d0402b015b:	48 85 d2             	test   %rdx,%rdx
ffff82d0402b015e:	0f 84 79 f7 ff ff    	je     ffff82d0402af8dd <dm_op+0x3d>
ffff82d0402b0164:	48 c7 c1 fe ff ff ff 	mov    $0xfffffffffffffffe,%rcx
ffff82d0402b016b:	48 83 c8 ff          	or     $0xffffffffffffffff,%rax
ffff82d0402b016f:	66 f0 0f b1 8a 98 09 	lock cmpxchg %cx,0x998(%rdx)
ffff82d0402b0176:	00 00 
```

2. Shipped Qubes OS 4.3.2 `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64` on `perf2bm` and `amd1bm`, `logs/01-baremetal-readonly.log`; matches `xen-syms-4.19.6` at `ffff82d0402ad793..ad7c4` in `logs/01-codegen-xen43.log`):
```text
   ad853:	8b 44 24 50          	mov    0x50(%rsp),%eax
   ad857:	41 3b 45 04          	cmp    0x4(%r13),%eax
   ad85b:	0f 83 9c f7 ff ff    	jae    0xacffd
   ad861:	49 8b 55 08          	mov    0x8(%r13),%rdx
   ad865:	48 8b 14 c2          	mov    (%rdx,%rax,8),%rdx
   ad869:	48 85 d2             	test   %rdx,%rdx
   ad86c:	0f 84 8b f7 ff ff    	je     0xacffd
   ad872:	48 c7 c1 fe ff ff ff 	mov    $0xfffffffffffffffe,%rcx
   ad879:	48 c7 c0 ff ff ff ff 	mov    $0xffffffffffffffff,%rax
   ad880:	66 f0 0f b1 8a e8 09 	lock cmpxchg %cx,0x9e8(%rdx)
   ad887:	00 00 
```

3. Live XTF execution (`logs/02-x44-0138-04-xen44-debug.log`; identical `SUCCESS` across 3/3 runs on `xen44` release, `xen44` debug, `xen43` release, and `xen43` debug):
```text
=== X44-0138-04 LIVE RUN 1 ===
target_domid=3
[2026-12-22 06:10:11] XL057-PV-STUB: mode=unlinked target=3 rc=-1
[2026-12-22 06:10:11] Success: unlinked PV64 rejected with -EPERMTest result: SUCCESS
Parsing config from /tmp/pv-linked.cfg
xc_domain_set_target(stub=5, target=3) -> rc=0
[2026-12-22 06:10:11] XL057-PV-STUB: nr_vcpus rc=0 vcpus=1
[2026-12-22 06:10:11] XL057-PV-STUB: 6 out-of-bounds vcpuid checks (1..0xffffffff) all returned -22 (-EINVAL)
[2026-12-22 06:10:11] XL057-PV-STUB: valid vcpuid=0 first_rc=0 second_while_paused_rc=-16
[2026-12-22 06:10:11] Success: linked PV64 stubdom dm_op inject_event checks passedTest result: SUCCESS
[2026-12-22 06:10:11] XL057-HVM-TARGET: self_dm_op_rc=-3
[2026-12-22 06:10:11] XL057-HVM-TARGET: ready
[2026-12-22 06:10:11] XL057-HVM-TARGET: received injected #BP (vector 3) OK
[2026-12-22 06:10:11] Success: HVM64 target received injected #BPTest result: SUCCESS
```
- **Normal-use check:**
  - Unmodified upstream `test-pv64-example` and `test-hvm64-example` passed `SUCCESS` on all four boots (`xen44` release, `xen44` debug, `xen43` release, `xen43` debug).
  - Across 3/3 runs on each of the four builds (`12/12` runs total), a target-linked PV64 stubdomain injected `#BP` (`vector = 3`, `type = XEN_DMOP_EVENT_hw_exc`, `vcpuid = 0`) into a live HVM64 guest via `HYPERVISOR_dm_op(XEN_DMOP_inject_event)`, observed `rc = 0` followed by `rc = -16` (`-EBUSY`) prior to guest resume, and the HVM64 guest handled `#BP` and exited with `Test result: SUCCESS`.
- **Evidence tier:**
  - Binary disassembly (`objdump`) of `xen-syms-4.22.0{,~debug}`, `xen-syms-4.19.6{,~debug}`, and shipped Qubes OS 4.3.2 `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`) confirming the unmasked 32-bit guest-controlled array load and dependent `lock cmpxchg`.
  - Live nested-Xen XTF execution (`12/12` runs across `xen44` and `xen43` release and debug) verifying PV64-stubdom -> HVM64 reachability, XSM target enforcement, architectural `-EINVAL` bounds handling, and normal event injection.
  - Microarchitectural Spectre v1 transient cache-allocation measurement: **not executed** (`blocked` under defensive-only / model-safety rules).
