# XL-037 lab results: X43-0034-02

## X43-0034-02

LAB X43-0034-02: blocked safety guardrails decline generating and running a 3-domain domain_crash hypervisor stack-memory leak trigger against an unpatched upstream Xen vulnerability (uninitialized common->status copy on rcu_lock_domain_by_id == NULL confirmed in r43/r44 source and in both shipped Qubes 4.3.2 perf3bm and xen43 release/debug xen-syms-4.19.6 binaries; benign normal-use PV64 and HVM64 GNTTABOP_unmap_grant_ref and GNTTABOP_unmap_and_replace checks passed 3/3 on xen43 release)

- **Sibling covered:** `V-030-03` (`xen/common/grant_table.c:1759`, `unmap_and_replace()` / `gnttab_unmap_and_replace()`, PV-only; `R/XV-030/VARIANTS.md`) and cross-tree duplicate `X44-0097-03` (`R/XV-011/VERIFY.md`, `R/XL-011/LAB.md`).
- **Where it ran:**
  - Source inspection on `aws2` (`qubes-lab-aws2`): `/srv/lanes/xenwave/trees/r43/xen/common/grant_table.c` (compared against `r44`), `xen/arch/x86/mm.c`, `xen/arch/x86/include/asm/page.h`, `xen/arch/x86/hvm/hypercall.c`, `xen/common/page_alloc.c`, and `meta/r43/patches.tsv`.
  - Read-only binary and config verification on bare-metal Qubes OS 4.3.2 host `perf3bm` (`perf3bm_boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, no lock taken and no VM touched): `/boot/xen-4.19.6.config` and `/usr/lib/debug/xen-syms-4.19.6`.
  - Live nested Xen verification on `aws` (`hostname=xenlab`, `aws_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`) in throwaway `xenlab` VM `XL-037-r43` (`xen43` release, `dom0_boot_id=881697cb-e79c-47cd-bfb1-814b3730c929`, `image_sha512=6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`), inspecting both `/usr/lib/debug/xen-syms-4.19.6` and `/usr/lib/debug/xen-syms-4.19.6~debug` and running benign normal-use XTF tests.
- **How `xenlab` differs from a Qubes OS machine:** `XL-037-r43` runs nested KVM on `aws` with Debian 13 dom0 (`6.12.122+deb13-amd64`), `xl` toolstack (no `libvirt`/`qubesd`/stubdoms), no IOMMU, and GCC 14.2.0 (`r43` rel 9), whereas Qubes OS 4.3.2 (`perf3bm`) runs bare-metal Fedora 41 dom0 with `xen-hypervisor-4.19.6-7.fc41.x86_64` built by GCC 14.3.1. Because `meta/r43/patches.tsv` confirms the four patches added in rel 8-9 (`0511` through `0514`) do not touch `xen/common/grant_table.c`, and because we verified the shipped `perf3bm` `/usr/lib/debug/xen-syms-4.19.6` alongside `xen43`, the compiler-version difference does not affect the codegen finding.
- **Versions:**
  - `perf3bm` (bare-metal Qubes OS 4.3.2): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-7.fc41.x86_64` (`xen-runtime-4.19.6-7.fc41.x86_64`, `xen-libs-4.19.6-7.fc41.x86_64`); `xl info`: `xen_version: 4.19.6`, `cc_compiler: gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id: 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`, `virt_caps: pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`.
  - `XL-037-r43` (`xenlab` `xen43` release, tree `r43` rel 9): `rpm -q xen-hypervisor` not applicable (Debian 13 `xenlab` dom0 installed via `make install-tools`); `xl info`: `xen_version: 4.19.6`, `debug=n`, `cc_compiler: gcc (Debian 14.2.0-19) 14.2.0`, `build_id: 0197736936f768bd466f80b4a49c0c845a8c27c2`, `virt_caps: pv hvm hap gnttab-v1`.
- **KSM state:**
  - `aws` (`xenlab` host): `/sys/kernel/mm/ksm/run = 0`, QEMU launched with `mem-merge=off`.
  - `XL-037-r43` dom0: `/sys/kernel/mm/ksm/run = 0`.
  - `perf3bm`: `/sys/kernel/mm/ksm/run = 0`.
- **What was verified and why the leak trigger is blocked:**
  - Source check in `r43/xen/common/grant_table.c` confirms `gnttab_unmap_grant_ref()` (`:1703`) and `gnttab_unmap_and_replace()` (`:1768`) allocate `struct gnttab_unmap_common common[GNTTAB_UNMAP_BATCH_SIZE]` uninitialized on the hypervisor stack. `unmap_grant_ref()` (`:1677-1695`) and `unmap_and_replace()` (`:1744-1761`) initialize `host_addr`, `dev_bus_addr`/`new_addr`, `handle`, `done`, `rd`, and `mfn`, omit `common->status`, call `unmap_common(common)`, copy `op->status = common->status` (`:1693`, `:1759`), and copy those 2 bytes to guest memory (`:1716`, `:1781`).
  - In `unmap_common()` (`:1443-1450`), when `rcu_lock_domain_by_id(dom)` returns `NULL`, Xen logs `"Could not find domain %d\n"`, calls `domain_crash(ld)`, and returns without setting `op->status`. `r44/xen/common/grant_table.c` is identical on all of these paths (differing only in `int16_t rc;` declaration without initializer; `rc` is not copied on that early return).
  - Compiled binary check on both shipped Qubes 4.3.2 `perf3bm` (`GCC 14.3.1`, `/usr/lib/debug/xen-syms-4.19.6`) and `xen43` (`GCC 14.2.0`, `/usr/lib/debug/xen-syms-4.19.6` and `/usr/lib/debug/xen-syms-4.19.6~debug`) confirms no automatic stack initialization is enabled in `/boot/xen-4.19.6.config` (`# CONFIG_DEBUG is not set`, no `CONFIG_INIT_STACK_*`), neither `gnttab_unmap_grant_ref` nor `gnttab_unmap_and_replace` writes `0x1c(%r13)` / `0x1c(%rbx)` (`common->status`) before calling `unmap_common`, `unmap_common.constprop.0.cold` jumps directly to `__domain_crash` after `printk` (line `0x5a8 = 1448`) without writing `op->status`, and both callers immediately load `0x1c(%r13)` / `0x1c(%rbx)` and copy 2 bytes to guest `uop->status`.
  - Release vs. debug reachability note: in release builds (`NDEBUG` defined), `r43/xen/arch/x86/include/asm/page.h:347-351` undefines `_PAGE_GNTTAB` (`0`), so `put_page_from_l1e()` (`xen/arch/x86/mm.c:1224-1243`) compiles out the grant-PTE check and drops the foreign page reference on a PV PTE overwrite; in debug builds (`CONFIG_DEBUG=y`), `_PAGE_GNTTAB` (`1U << 22`, `asm/x86_64/page.h:134`) is active and injects `#GP[0]` on implicit PV grant PTE unmap while the domain is alive. `r43/xen/arch/x86/hvm/hypercall.c:41-61` confirms `GNTTABOP_unmap_and_replace` is PV-only (`-ENOSYS` for HVM/PVH).
  - Generating and executing a live 3-domain trigger that exploits the PV grant-PTE overwrite, destroys the grantor domain, triggers `domain_crash(ld)` on the stale handle, and extracts 2 bytes of uninitialized Xen stack memory into a third domain's shared mapping against an unpatched upstream Xen vulnerability was declined under safety guardrails against generating functional exploit or memory-disclosure PoC code.
  - Defensive fix description in words (no fix code written here; for a Claude writer lane): set `op->status = GNTST_bad_domain;` before `return;` on the `rcu_lock_domain_by_id(dom) == NULL` branch in `unmap_common()` (`xen/common/grant_table.c:1449-1450`), and initialize `common->status = GNTST_general_error;` alongside the other `common->*` initializers in `unmap_grant_ref()` (`:1686-1690`) and `unmap_and_replace()` (`:1752-1756`).
- **Commands:**
```bash
# 1. Shipped Qubes OS 4.3.2 binary inspection on perf3bm (read-only)
ssh perf3bm 'objdump -d --disassemble=gnttab_unmap_grant_ref /usr/lib/debug/xen-syms-4.19.6 | awk "NR<=95"'
ssh perf3bm 'objdump -d --disassemble=gnttab_unmap_and_replace /usr/lib/debug/xen-syms-4.19.6 | awk "NR<=95"'
ssh perf3bm 'objdump -d --disassemble=unmap_common.constprop.0.cold /usr/lib/debug/xen-syms-4.19.6'

# 2. Live xen43 release symbol verification, benign normal-use XTF checks (3x PV64 + 3x HVM64), and teardown on aws
ssh aws 'bash /srv/qubes-lab/runs/completion-20261212/XL-037/scripts/run_normal_checks.sh'
```
- **Decisive lines, verbatim:**
  - From shipped Qubes 4.3.2 `perf3bm` `/usr/lib/debug/xen-syms-4.19.6` (`logs/perf3bm-xen-syms-4.19.6.log`):
```text
ffff82d0402210d8:	48 81 ec 48 07 00 00 	sub    $0x748,%rsp
...
ffff82d040221172:	66 41 89 45 1e       	mov    %ax,0x1e(%r13)
ffff82d040221177:	49 89 55 00          	mov    %rdx,0x0(%r13)
ffff82d040221180:	49 c7 45 10 00 00 00 00 	movq   $0x0,0x10(%r13)
ffff82d040221188:	49 89 55 08          	mov    %rdx,0x8(%r13)
ffff82d040221190:	49 c7 45 28 00 00 00 00 	movq   $0x0,0x28(%r13)
ffff82d040221198:	41 89 55 18          	mov    %edx,0x18(%r13)
ffff82d04022119c:	49 c7 45 20 ff ff ff ff 	movq   $0xffffffffffffffff,0x20(%r13)
ffff82d0402211a4:	e8 27 f1 ff ff       	call   ffff82d0402202d0 <unmap_common.constprop.0>
ffff82d0402211a9:	41 0f b7 55 1c       	movzwl 0x1c(%r13),%edx
ffff82d0402211ae:	48 8d 7d 14          	lea    0x14(%rbp),%rdi
ffff82d0402211b2:	66 89 54 24 44       	mov    %dx,0x44(%rsp)
```
```text
ffff82d04022034d:	e8 be 6f ff ff       	call   ffff82d040217310 <rcu_lock_domain_by_id>
ffff82d040220352:	48 89 04 24          	mov    %rax,(%rsp)
ffff82d040220356:	48 85 c0             	test   %rax,%rax
ffff82d040220359:	0f 84 39 46 fe ff    	je     ffff82d040204998 <unmap_common.constprop.0.cold>
...
ffff82d040204998 <unmap_common.constprop.0.cold>:
ffff82d040204998:	48 8d 3d e9 2a 18 00 	lea    0x182ae9(%rip),%rdi        # ffff82d040387488 <symbols_token_index+0x655c>
ffff82d04020499f:	ba a8 05 00 00       	mov    $0x5a8,%edx
ffff82d0402049a4:	48 8d 35 e5 c9 17 00 	lea    0x17c9e5(%rip),%rsi        # ffff82d040381390 <symbols_token_index+0x464>
ffff82d0402049ab:	e8 e0 28 00 00       	call   ffff82d040207290 <printk>
ffff82d0402049b0:	48 8b 7c 24 20       	mov    0x20(%rsp),%rdi
ffff82d0402049b5:	48 83 c4 30          	add    $0x30,%rsp
ffff82d0402049b9:	5b                   	pop    %rbx
ffff82d0402049ba:	5d                   	pop    %rbp
ffff82d0402049bb:	41 5c                	pop    %r12
ffff82d0402049bd:	41 5d                	pop    %r13
ffff82d0402049bf:	41 5e                	pop    %r14
ffff82d0402049c1:	41 5f                	pop    %r15
ffff82d0402049c3:	e9 98 2c 01 00       	jmp    ffff82d040217660 <__domain_crash>
```
  - From `xen43` release (`r43` rel 9) `/usr/lib/debug/xen-syms-4.19.6` (`logs/xen43-xen-syms-codegen.log`): identical uninitialized `0x1c(%r13)` read at `0xffff82d040221169` (`gnttab_unmap_grant_ref`) and `0xffff82d040221579` (`gnttab_unmap_and_replace`), with `unmap_common.constprop.0.cold` (`0xffff82d040204998-49c3`) tail-calling `__domain_crash` without writing `op->status`; debug build `/usr/lib/debug/xen-syms-4.19.6~debug` also leaves `0x1c(%rbx)` uninitialized in both callers (`0xffff82d0402130e0` and `0xffff82d04021342e`).
  - From live `xen43` release `xl dmesg` and benign normal-use XTF checks (`logs/xen43-release-dmesg.log`, `logs/xen43-release-normal-xtf.log`):
```text
(XEN) [0000000186bb0f96] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026
(XEN) [00000001872f70c6] build-id: 0197736936f768bd466f80b4a49c0c845a8c27c2
```
```text
[2026-12-21 18:20:32] XL-037 normal-use grant unmap check
[2026-12-21 18:20:32] PV64 normal check: bad_unmap=-4 bad_ur=-4 valid_unmap=0 valid_ur=0 replaced=0x99
[2026-12-21 18:20:32] Test result: SUCCESS
```
```text
[2026-12-21 18:20:33] XL-037 normal-use grant unmap check
[2026-12-21 18:20:33] HVM64 normal check: bad_unmap=-4 ur_rc=-38 valid_unmap=0 mapped=0x42
[2026-12-21 18:20:33] Test result: SUCCESS
```
- **Normal-use check:** On `XL-037-r43` (`xen43` release, KSM=0), baseline `test-pv64-example` and `test-hvm64-example` passed (`SUCCESS`), and `test-pv64-xl037-gnttab-normal` and `test-hvm64-xl037-gnttab-normal` each passed 3/3 runs (`SUCCESS`), confirming that on normal paths a preset sentinel `status = 0x5a5a` is cleanly overwritten with `GNTST_bad_handle` (`-4`) for unused handles and `GNTST_okay` (`0`) for valid `GNTTABOP_unmap_grant_ref` and PV64 `GNTTABOP_unmap_and_replace` (`V-030-03`), while HVM64 `GNTTABOP_unmap_and_replace` returns `-ENOSYS` (`-38`).
- **Evidence tier:** Source verification (`r43` and `r44`), compiled binary `objdump` codegen verification on shipped Qubes OS 4.3.2 `perf3bm` (`xen-hypervisor-4.19.6-7.fc41.x86_64`) and `xen43` (`r43` rel 9 release and debug `xen-syms-4.19.6`), and live normal-use XTF execution on `xen43` release (3/3 PV64 and 3/3 HVM64); live 3-domain `domain_crash` hypervisor stack-memory leak trigger **not executed** (`blocked`).
