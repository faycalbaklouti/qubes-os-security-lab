# XL-037 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T18:11:44Z

## Scope and inputs

- Lead: `X43-0034-02` (`xen/common/grant_table.c:1448`), plus its duplicate sibling `V-030-03` (`xen/common/grant_table.c:1759`, `unmap_and_replace()` / `gnttab_unmap_and_replace()`).
- Verifier entry: `R/XV-030/VERIFY.md` (`X43-0034-02`) and `R/XV-030/VARIANTS.md` (`V-030-03`).
- Finder entry: `R/XF43-0034/FINDINGS.md` (`X43-0034-02`).
- Cross-tree duplicate: `X44-0097-03` (`R/XV-011/VERIFY.md`, `R/XL-011/LAB.md`).
- Model running this lane: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No fix code is written here (both per brief and per standing rule).

## Source and compiled binary verification (`r43`, `4.19.6`)

- `r43/xen/common/grant_table.c:1703` (`gnttab_unmap_grant_ref`) and `:1768` (`gnttab_unmap_and_replace`) declare `struct gnttab_unmap_common common[GNTTAB_UNMAP_BATCH_SIZE]` uninitialized on the Xen stack.
- `unmap_grant_ref()` (`:1677-1695`) and `unmap_and_replace()` (`:1744-1761`) initialize `host_addr`, `dev_bus_addr`/`new_addr`, `handle`, `done`, `rd`, and `mfn`, but not `common->status`, then copy `op->status = common->status` (`:1693`, `:1759`) which the caller writes to guest memory (`:1716`, `:1781`).
- In `unmap_common()` (`:1443-1450`), when `rcu_lock_domain_by_id(dom)` returns `NULL`, Xen logs `"Could not find domain %d\n"`, calls `domain_crash(ld)`, and returns without setting `op->status`.
- `r43/xen/arch/x86/include/asm/page.h:347-351` undefines `_PAGE_GNTTAB` (`0`) under `NDEBUG` (release builds), so `put_page_from_l1e()` (`r43/xen/arch/x86/mm.c:1224-1243`) compiles out the `_PAGE_GNTTAB` check in release builds and drops the foreign page reference on a PV PTE overwrite; in debug builds (`CONFIG_DEBUG=y`, `NDEBUG` unset), `_PAGE_GNTTAB` (`1U << 22`, `asm/x86_64/page.h:134`) is active and injects `#GP[0]` on implicit PV grant PTE unmap while the domain is alive.
- `r43/xen/arch/x86/hvm/hypercall.c:41-61` confirms `GNTTABOP_unmap_and_replace` is PV-only (`hvm_grant_table_op()` returns `-ENOSYS`).
- `meta/r43/patches.tsv` confirms the four patches separating `perf3bm`'s `xen-hypervisor-4.19.6-7.fc41` from `r43` rel 9 (`0511`–`0514`) do not touch `xen/common/grant_table.c`.
- Shipped Qubes OS 4.3.2 binary verification on `perf3bm` (`/usr/lib/debug/xen-syms-4.19.6`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, GCC 14.3.1, `/boot/xen-4.19.6.config` has `# CONFIG_DEBUG is not set`, no stack auto-init):
  - `gnttab_unmap_grant_ref` (`0xffff82d0402210c0`): `sub $0x748, %rsp` (`+0x18`), stores fields at `0x0`, `0x8`, `0x10`, `0x18`, `0x1e`, `0x20`, `0x28` of `%r13` (`common[i]`), never writes `0x1c(%r13)` (`status`), calls `unmap_common.constprop.0` (`0xffff82d0402211a4`), then loads `movzwl 0x1c(%r13), %edx` (`0xffff82d0402211a9`) and copies 2 bytes (`$0x2`) to guest `uop->status`.
  - `gnttab_unmap_and_replace` (`0xffff82d0402214d0`, `V-030-03`): identical stack allocation (`sub $0x748, %rsp`), omits `0x1c(%r13)`, calls `unmap_common.constprop.0` (`0xffff82d0402215b4`), reads `movzwl 0x1c(%r13), %edx` (`0xffff82d0402215b9`), and copies 2 bytes to guest `uop->status`.
  - `unmap_common.constprop.0` (`0xffff82d04022034d-0359`) jumps on `rcu_lock_domain_by_id == NULL` to `unmap_common.constprop.0.cold` (`0xffff82d040204998-49c3`), which calls `printk` (`$0x5a8` = line 1448) and tail-calls `__domain_crash` without writing `0x1c(%rbx)`.

## Safety boundary and lab plan

- Generating and running the 3-domain `domain_crash(ld)` hypervisor stack-memory leak trigger (PV grant PTE overwrite + grantor teardown + stale handle unmap + cross-domain extraction of 2 uninitialized Xen stack bytes) for an unpatched upstream Xen vulnerability is declined under safety guardrails against generating functional exploit / memory-disclosure PoC triggers.
- Live `xenlab` (`xen43` release) execution will verify the `r43` rel 9 build (`xen-syms-4.19.6` and `~debug`), `xl info`, KSM=0, and 3/3 normal-use XTF checks (`test-pv64-xl037-gnttab-normal` and `test-hvm64-xl037-gnttab-normal`) covering valid and invalid-handle `GNTTABOP_unmap_grant_ref` and `GNTTABOP_unmap_and_replace`.
