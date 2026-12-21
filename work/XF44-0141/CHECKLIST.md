# Chunk X44-0141 Bug-Class Checklist (`xen/include/xen/ioreq.h:1-151`)

## a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked `ioreq_mmio_first_byte()` (`xen/include/xen/ioreq.h:60-65`): computes `p->addr - (p->count - 1UL) * p->size` when `p->df` is non-zero, else `p->addr`. `1UL` promotes `p->count - 1UL` and the product `* p->size` to 64-bit `unsigned long` (`paddr_t` on x86_64, `xen/arch/x86/include/asm/types.h:4`) before subtracting from `uint64_t p->addr` (`xen/include/public/hvm/ioreq.h:36-39`), avoiding 32-bit multiplication overflow or signed extension. Traced all callers (`xen/arch/x86/hvm/intercept.c:26`, `xen/arch/x86/hvm/stdvga.c:77`, `xen/common/ioreq.c:1133`):
  - `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:236,283-294`) rejects sizes `> sizeof(long)` or non-power-of-two, and for `IOREQ_TYPE_COPY` with `p.count > 1` clamps `p.count` to `min(p.count, (p.df ? (off + p.size) : tail) / p.size)` (or `1` when `tail < p.size`), guaranteeing `p.count >= 1` (upstream string emulation skips `reps == 0` in `get_rep_prefix` at `xen/arch/x86/x86_emulate/x86_emulate.c:522-536` and clips `reps <= 4096` in `hvmemul_virtual_to_linear` / `hvmemul_linear_to_phys` at `xen/arch/x86/hvm/emulate.c:870,980`) and `(p.count - 1UL) * p.size <= off <= p.addr` when `p.df == 1`.
  - `stdvga_mem_accept()` (`xen/arch/x86/hvm/stdvga.c:76`), `stdvga_mem_write()` (`xen/arch/x86/hvm/stdvga.c:57`), and `hvm_mmio_internal()` (`xen/arch/x86/hvm/intercept.c:323`) all operate with `p->count == 1` (`stdvga_mem_write` and `hvm_mmio_internal` also zero-initialize `df = 0`).
- Checked `ioreq_mmio_last_byte()` (`xen/include/xen/ioreq.h:67-74`): copies `uint32_t p->size` into `unsigned long size` (`line 69`) before computing `p->addr + size - 1` (`df != 0`) or `p->addr + (p->count * size) - 1` (`df == 0`). Traced all callers (`xen/arch/x86/hvm/intercept.c:34`, `xen/arch/x86/hvm/stdvga.c:78`, `xen/common/ioreq.c:1134`): `size` is always non-zero (`{1, 2, 4, 8}` from `hvmemul_phys_mmio_access` at `xen/arch/x86/hvm/emulate.c:1068-1070`, `linear_read`/`linear_write` at `emulate.c:1299,1359`, `rep_movs`/`rep_stos`/`clzero`, or `size = 1` in `hvm_mmio_internal` at `xen/arch/x86/hvm/intercept.c:324`). On x86_64, guest GPAs from emulated paging (`paging_gva_to_gfn`, `<= 52` bits) or unpaged 32-bit linear addresses (`emulate.c:873-876`), as well as `hvm_mmio_internal(gpa)` from hardware EPT/NPT faults (`xen/arch/x86/hvm/hvm.c:1869,3290`), stay bounded by architectural physical address width (`<= 52` bits), so adding `p->count * size` (`<= 4096`) and subtracting `1` cannot wrap 64-bit `paddr_t`, and `ioreq_mmio_first_byte(p) <= ioreq_mmio_last_byte(p)` holds for `rangeset_contains_range()` (`xen/common/rangeset.c:258`).
- Checked `NR_IO_RANGE_TYPES` and `MAX_NR_IO_RANGES` (`xen/include/xen/ioreq.h:39-40,55`): `NR_IO_RANGE_TYPES` is `XEN_DMOP_IO_RANGE_PCI + 1` (`3`, matching `0..2` in `xen/include/public/hvm/dm_op.h:127-129`) and sizes `struct ioreq_server::range[NR_IO_RANGE_TYPES]`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked lines `1-151` of `xen/include/xen/ioreq.h`: none of `ioreq_mmio_first_byte()`, `ioreq_mmio_last_byte()`, `ioreq_needs_completion()`, `arch_vcpu_ioreq_completion()`, or `HANDLE_BUFIOREQ()` index into any array. `struct ioreq_server::range[NR_IO_RANGE_TYPES]` (`line 55`) is only declared here; array indexing into `s->range[type]` occurs in `xen/common/ioreq.c` rather than in this header.
- Leads produced: none.

## c. Double fetches and guest memory copy helpers (`copy_from_guest`, `copy_to_guest`, `guest_handle_okay`)
- Checked pointer provenance for `const ioreq_t *p` / `const ioreq_t *ioreq` across `ioreq_mmio_first_byte()` (`line 60`), `ioreq_mmio_last_byte()` (`line 67`), and `ioreq_needs_completion()` (`line 76`):
  - `ioreq_mmio_first_byte()` and `ioreq_mmio_last_byte()` are called only on hypervisor stack-allocated `ioreq_t p` structures in `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:218,299,382`), `stdvga_mem_write()` (`xen/arch/x86/hvm/stdvga.c:53,61`), and `hvm_mmio_internal()` (`xen/arch/x86/hvm/intercept.c:320,328`), never on the shared `iopage` mapped by a stub domain (`s->ioreq.va`).
  - `ioreq_needs_completion()` is called on `&vio->req` / `&curr->io.req` / `&sv->vcpu->io.req` (`xen/arch/x86/hvm/emulate.c:443,2763`, `xen/arch/x86/hvm/io.c:110`, `xen/common/ioreq.c:202-203,223`), which is Xen-private per-vCPU state in `struct vcpu`, distinct from the shared `iopage` slot read once earlier in `wait_for_io()` (`xen/common/ioreq.c:157,181,202`).
- Checked for `copy_from_guest` / `copy_to_guest` / `__copy_*` calls: none appear in `xen/include/xen/ioreq.h`.
- Leads produced: none.

## d. Locking, RCU, and races with vCPU or domain teardown / use-after-free
- Checked `struct ioreq_page`, `struct ioreq_vcpu`, and `struct ioreq_server` definitions (`xen/include/xen/ioreq.h:26-58`) and inline functions (`lines 60-81, 118-122`):
  - `ioreq_mmio_first_byte()` and `ioreq_mmio_last_byte()` operate purely on thread-local stack `ioreq_t` instances.
  - `ioreq_needs_completion()` reads `v->io.req` exclusively on `current` (`hvmemul_do_io`, `_hvm_emulate_one`, `handle_pio`, and `vcpu_ioreq_handle_completion` invoked from `hvm_do_resume(current)` at `xen/arch/x86/hvm/hvm.c:533`).
  - `HANDLE_BUFIOREQ(s)` (`lines 83-84`) tests `s->bufioreq_handling != HVM_IOREQSRV_BUFIOREQ_OFF`; `bufioreq_handling` is immutable after `ioreq_server_init()` (`xen/common/ioreq.c:653-664`).
- Leads produced: none.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant maps)
- Checked `xen/include/xen/ioreq.h:1-151`: the header holds struct definitions, arithmetic/predicate inlines, and prototypes, and performs no page, domain, or grant reference manipulation. (`struct ioreq_page::page` and `struct ioreq_server::target, *emulator` lifetimes are managed in `xen/common/ioreq.c` and `xen/arch/x86/hvm/ioreq.c`.)
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all four inline functions in `xen/include/xen/ioreq.h:60-81,118-122`: none mutate any state (`const ioreq_t *` inputs in the first three; side-effect-free `return false` after `ASSERT_UNREACHABLE()` in the `#else` stub at `lines 118-122`).
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked `xen/include/xen/ioreq.h:1-151`: contains no loops, hypercall continuations, or preemption points.
- Leads produced: none.

## h. Checks existing only as `ASSERT()`, and `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()` paths
- Checked `arch_vcpu_ioreq_completion()` (`xen/include/xen/ioreq.h:115-123`): contains `ASSERT_UNREACHABLE(); return false;` in the `#ifndef CONFIG_ARCH_VCPU_IOREQ_COMPLETION` `#else` branch (`lines 118-122`). Verified in `xen/arch/x86/hvm/Kconfig:27-30` and `meta/r44/build/dwarf-functions.tsv:1287` that the Qubes x86_64 build enables `CONFIG_HVM=y` and `CONFIG_INTEL_VMX=y`, selecting `CONFIG_ARCH_VCPU_IOREQ_COMPLETION=y`, so the `#else` inline stub is not compiled into `xen-syms` (and even in a non-VMX build, upstream commit `b7056d684c` changed its fallback return value to `false` to propagate failure cleanly).
- Checked `ioreq_mmio_first_byte()` and `ioreq_mmio_last_byte()` (`lines 60-74`) for reliance on caller `ASSERT(p.count)` (`xen/arch/x86/hvm/emulate.c:294`) or `ASSERT(size != 0)` (`emulate.c:1067`): traced release-build paths and confirmed non-assertion checks enforce `count >= 1` (`get_rep_prefix` `max_reps == 0` early exit at `x86_emulate.c:522-536`; `one_rep = 1` in single-access paths; `min(..., >= 1)` clamping at `emulate.c:288-292`) and `size >= 1` (`linear_read`/`linear_write` zero-byte copy returns `HVMTRANS_okay` before MMIO fallback; `hvmemul_do_io` rejects invalid sizes at `emulate.c:236`).
- Leads produced: none.

## i. Uninitialized data or padding copied to a guest
- Checked `xen/include/xen/ioreq.h:1-151`: `struct ioreq_page`, `struct ioreq_vcpu`, and `struct ioreq_server` (`lines 26-58`) are hypervisor-internal structures never copied to guests or stub domains, and none of the four inline functions copy structures or buffers to a guest.
- Leads produced: none.

## j. 32-bit compat translation, PV / HVM / PVH differences, and cross-vCPU state
- Checked PV vs HVM vs PVH paths and 32-bit guest addressing:
  - PV guests (including PV64 stub domains) do not execute HVM/PVH MMIO/PIO emulation traps targeting `current->io.req`; `ioreq_mmio_first_byte()`, `ioreq_mmio_last_byte()`, and `ioreq_needs_completion()` run only for HVM and PVH domains.
  - Checked 32-bit / real-mode / unpaged HVM/PVH guests (`!(CR0 & X86_CR0_PG)` at `xen/arch/x86/hvm/emulate.c:873-876` and 16/32-bit effective-address wrapping in `hvmemul_virtual_to_linear` at `emulate.c:993-1000`): `truncate_ea_and_reps()` in `x86_emulate.c:2179-2180,2226` prevents EA index register wrap before `hvmemul_do_io()` clamps `p.count` within a single 4 KiB GFN, preserving `ioreq_mmio_first_byte()` / `ioreq_mmio_last_byte()` invariants across 16-bit, 32-bit, and 64-bit guest modes.
  - Checked PCI config cycles (`0xcf8`/`0xcfc`) in `ioreq_needs_completion()` (`lines 76-81`): `ioreq_server_select()` mutates only the local `p.type` copy to `IOREQ_TYPE_PCI_CONFIG` (`xen/common/ioreq.c:1144`) while `vio->req.type` stays `IOREQ_TYPE_PIO`, keeping `ioreq_needs_completion(&vio->req)` consistent with `hvmemul_do_io()` reissue validation (`xen/arch/x86/hvm/emulate.c:251`).
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- Checked `xen/include/xen/ioreq.h:1-151`: contains no hypercall entry points or privileged operations requiring `xsm_*` hooks; `ioreq_server_dm_op()` (`line 111`) is only declared here and runs behind `dm_op()`'s `xsm_dm_op(XSM_DM_PRIV, d)` check in `xen/arch/x86/hvm/dm.c`.
- Leads produced: none.

## l. File XSA history and variant search
- Checked `xsa-history.tsv` for `xen/include/xen/ioreq.h` (no direct XSAs touching `ioreq.h`) and reviewed the four XSAs touching sibling `xen/arch/x86/hvm/ioreq.c` (`XSA-222` `a0cce6048d01`, `XSA-238` `d59e55b018cf`, `XSA-262` `92938e5d1496`, `XSA-276` `f6b6ae78679b`) plus `XSA-463` (`stdvga_mem_accept` range/count check calling `ioreq_mmio_first_byte` / `ioreq_mmio_last_byte`):
  - `XSA-238` concerned inverted/bogus `[start, end]` range checks; verified `ioreq_mmio_first_byte(p) <= ioreq_mmio_last_byte(p)` holds for all caller-reachable `ioreq_t` values (`count >= 1`, `size in {1, 2, 4, 8}`, page-clamped `count` when `count > 1`).
  - `XSA-262` concerned a stub domain mutating the shared `iopage` `state` field out of order; verified `ioreq_needs_completion()` (`lines 76-81`) never reads the stub-domain-shared `iopage` and only inspects Xen-private `v->io.req`.
- Leads produced: none.
