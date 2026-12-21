# Findings for X43-0016 (`xen/arch/x86/hvm/emulate.c:2920-3257`, tree `r43`)

## LEAD X43-0016-01 | xen/arch/x86/hvm/emulate.c:3159 | hvmemul_cache_disable dereferences NULL or freed hvm_io.cache when vlapic_init_sipi_action races with domain teardown

### Path from the attacker to the line
1. **Guest entry point (HVM or PVH qube, ring 0):** guest writes to its virtual LAPIC ICR with delivery mode `APIC_DM_INIT` or `APIC_DM_STARTUP`, via either xAPIC MMIO (`0xfee00300`) -> `vlapic_reg_write` (`xen/arch/x86/hvm/vlapic.c:858-860`) or x2APIC `WRMSR` (`MSR_X2APIC_ICR`) -> `vlapic_msr_set` -> `vlapic_reg_write` -> `vlapic_ipi` (`xen/arch/x86/hvm/vlapic.c:494-518`).
2. `vlapic_ipi` (`xen/arch/x86/hvm/vlapic.c:507-518`) pauses the sending vCPU asynchronously and schedules the per-vCPU VCPU-context tasklet `vlapic->init_sipi.tasklet` (`vlapic_init_sipi_action`, initialized at `vlapic.c:1690`):
   - `vcpu_pause_nosync(vlapic_vcpu(vlapic))` (`vlapic.c:514`)
   - `vlapic->init_sipi.icr = icr_low; vlapic->init_sipi.dest = dest;` (`vlapic.c:515-516`)
   - `tasklet_schedule(&vlapic->init_sipi.tasklet)` (`vlapic.c:517`) -> `tasklet_schedule_on_cpu` (`xen/common/tasklet.c:54-71`).
3. **Concurrent domain teardown (triggered by guest self-shutdown/crash or dom0 destroy):** dom0 calls `XEN_DOMCTL_destroydomain` -> `domain_kill` (`xen/common/domain.c:1007-1055`):
   - `domain_pause(d)` (`common/domain.c:1019`) waits only for guest vCPUs to deschedule (`vcpu_sleep_sync`, `common/domain.c:1336-1337`), not for idle-vCPU tasklets.
   - `domain_relinquish_resources(d)` (`common/domain.c:1033`) -> `xen/arch/x86/domain.c:2543` -> `hvm_domain_relinquish_resources(d)` (`xen/arch/x86/hvm/hvm.c:727-750`) calls `hvmemul_cache_destroy(v)` (`hvm.c:748-749`), which executes `XFREE(v->arch.hvm.hvm_io.cache)` (`xen/arch/x86/include/asm/hvm/emulate.h:126`), freeing `cache` and setting `v->arch.hvm.hvm_io.cache = NULL`.
   - `tasklet_kill(&vlapic->init_sipi.tasklet)` is only called later in `vlapic_destroy(v)` (`vlapic.c:1705`) <- `hvm_vcpu_destroy(v)` (`hvm.c:1682`) <- `arch_vcpu_destroy(v)` (`arch/x86/domain.c:629`) <- `complete_domain_destroy` (RCU callback after `put_domain(d)` drops `d->refcnt` to 0).
4. **Tasklet execution after or during `hvmemul_cache_destroy(v)`:** idle vCPU runs `do_tasklet` (`xen/common/tasklet.c:107,126`) -> `do_tasklet_work` (`tasklet.c:78,94`) -> `vlapic_init_sipi_action` (`vlapic.c:317-338`, no `d->is_dying` check) -> `vlapic_init_sipi_one` (`vlapic.c:273-315`) -> `hvmemul_cancel(target)` (`vlapic.c:312`, `xen/arch/x86/hvm/emulate.c:152-164`) -> `hvmemul_cache_disable(target)` (`xen/arch/x86/hvm/emulate.c:3157-3165`).

### What the attacker controls and what goes wrong
An untrusted HVM or PVH guest controls `icr_low` (e.g., `APIC_DM_INIT | APIC_INT_LEVELTRIG` for INIT de-assert, which skips `vcpu_reset` and jumps straight to `hvmemul_cancel(target)` at `vlapic.c:284-286,312`, or `APIC_DM_INIT` assert / `APIC_DM_STARTUP`) and `dest`/shorthand (`APIC_DEST_SELF`, `APIC_DEST_ALLINC`, or `APIC_DEST_ALLBUT`), and can trigger domain shutdown/crash concurrently (e.g., via `SCHEDOP_shutdown` or triple fault on another vCPU, or during normal qube teardown). If the qube is an HVM with a stub domain holding foreign page mappings, `d->refcnt` stays non-zero after `hvm_domain_relinquish_resources(d)`, delaying `complete_domain_destroy` and `vlapic_destroy(v)`.

`hvmemul_cache_disable` (`xen/arch/x86/hvm/emulate.c:3157-3165`) dereferences `v->arch.hvm.hvm_io.cache` unconditionally with no NULL check and no lock against `hvmemul_cache_destroy`:

```c
unsigned int hvmemul_cache_disable(struct vcpu *v)
{
    struct hvmemul_cache *cache = v->arch.hvm.hvm_io.cache;
    unsigned int token = cache->num_ents;

    cache->num_ents = cache->max_ents + 1;

    return token;
}
```

Meanwhile `hvm_domain_relinquish_resources` (`xen/arch/x86/hvm/hvm.c:748-750`) frees and NULLs `v->arch.hvm.hvm_io.cache` while `vlapic->init_sipi.tasklet` is still live:

```c
    for_each_vcpu ( d, v )
        hvmemul_cache_destroy(v);
```

and `vlapic_init_sipi_one` (`xen/arch/x86/hvm/vlapic.c:312`) unconditionally calls `hvmemul_cancel(target)` -> `hvmemul_cache_disable(target)` without checking `target->domain->is_dying`.

Consequences:
- **`shown` — Xen Ring-0 NULL pointer dereference (host crash / panic):** If `hvmemul_cache_destroy(target)` has already cleared `target->arch.hvm.hvm_io.cache = NULL`, reading `cache->num_ents` at `emulate.c:3160` faults at address `0x0` in Xen Ring 0, crashing the entire host (in both release and debug builds).
- **`shown` — Xen heap use-after-free read and write:** If `hvmemul_cache_disable(target)` loads `cache` at `emulate.c:3159` concurrently with `XFREE(v->arch.hvm.hvm_io.cache)` in `hvmemul_cache_destroy`, lines `3160-3162` read `cache->num_ents`/`cache->max_ents` and write `cache->max_ents + 1` to freed xenheap memory.
- **`inferred` — Host memory corruption:** If the freed xenheap chunk backing `struct hvmemul_cache` is reallocated before line `3162` executes, writing `cache->max_ents + 1` corrupts the first 4 bytes of the reallocated object, though winning a reallocation window is harder than causing a host crash.

### Preconditions under Qubes defaults and unknowns
- Domain type: any HVM qube (e.g., `sys-net`, `sys-usb`, HVM AppVMs/Templates) or any PVH qube (default Qubes AppVMs), because both have `has_vlapic(d)` enabled (`X86_EMU_LAPIC`).
- Config: `CONFIG_HVM=y`, `# CONFIG_XSM is not set` (dummy XSM policy), `# CONFIG_DEBUG is not set` — all match Qubes OS 4.3 `r43/xen/.config`.
- Precondition: SMP host (>= 2 pCPUs) and a domain teardown (`domain_kill` -> `hvm_domain_relinquish_resources`) occurring while `vlapic->init_sipi.tasklet` is queued or executing on another pCPU.
- Unknown: how wide and reliable the SMP timing window is under real Qubes scheduling without artificial pCPU contention (especially because `tasklet_schedule` raises `SCHEDULE_SOFTIRQ` promptly while `qubesd`/`xl` IPC into `XEN_DOMCTL_destroydomain` takes milliseconds, unless another tasklet/vCPU or multi-vCPU `for_each_vcpu` reset in `vlapic_init_sipi_action` stretches execution across teardown).

### Decisive observation for a lab test
During teardown of an HVM or PVH guest that issues LAPIC ICR `APIC_DM_INIT` or `APIC_DM_STARTUP` writes right before or concurrently with domain destruction on a multi-pCPU host, observe Xen serial/hypervisor output (`xl dmesg`) for a Ring-0 page fault (`#PF` at NULL/offset `0x0`) in `hvmemul_cache_disable` called from `hvmemul_cancel` <- `vlapic_init_sipi_one` <- `vlapic_init_sipi_action` <- `do_tasklet` concurrent with `hvm_domain_relinquish_resources` -> `hvmemul_cache_destroy`.

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes`): `git log -L :hvmemul_cache_disable:xen/arch/x86/hvm/emulate.c` shows only the introducing commit `2efbc2d446` (`x86/HVM: implement memory read caching for insn emulation`); `git log -L :hvm_domain_relinquish_resources:xen/arch/x86/hvm/hvm.c` and `git log -L :vlapic_init_sipi_action:xen/arch/x86/hvm/vlapic.c` confirm the bug is **unfixed** in newest upstream (`emulate.c:3097-3105`, `hvm.c:736-759`, `vlapic.c:1719-1731`).
- `xsa-history.tsv`: no XSA covers this teardown race on `hvmemul_cache_disable` / `hvmemul_cache_destroy` / `vlapic_destroy` (`XSA-190`, `XSA-203`, `XSA-239`, `XSA-491`, `XSA-510` address unrelated sites in `emulate.c`).
- Tracker (`/srv/qubes-lab/tracker`): grep for `hvmemul_cache_disable`, `hvmemul_cache_destroy`, and `vlapic_init_sipi` found that parallel `r44` finder lane `XF44-0054` (`/srv/qubes-lab/tracker/work/XF44-0054/FINDINGS.md`, `LEAD X44-0054-01` at `xen/arch/x86/hvm/vlapic.c:1725`) already recorded this same `vlapic_destroy` / `hvm_domain_relinquish_resources` / `hvmemul_cache_disable` teardown race from the `vlapic.c` side. (`XF44-0033` missed it on `hvmemul_cache_disable`.) No published upstream issue/PR or advisory exists yet.

### Other tree (`r44`) comparison
`r44` has the exact same vulnerable code:
- `r44/xen/arch/x86/hvm/emulate.c:3095-3103` (`hvmemul_cache_disable`): identical body, no NULL check.
- `r44/xen/arch/x86/hvm/hvm.c:742-765` (`hvm_domain_relinquish_resources`): calls `hvmemul_cache_destroy(v)` (`XVFREE(v->arch.hvm.hvm_io.cache)`) without killing `vlapic->init_sipi.tasklet`.
- `r44/xen/arch/x86/hvm/vlapic.c:313-334` (`vlapic_init_sipi_action`) and `1718-1730` (`vlapic_destroy`): identical late `tasklet_kill` in `vlapic_destroy` with no `is_dying` check in `vlapic_init_sipi_action`.

### Variants
- Ran `xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_cache_disable -k 15` and `xenidx.py query --tree r43 "tasklet or teardown callback dereferencing freed vcpu pointer after domain relinquish resources" -k 15`.
- Checked hits:
  - `xen/arch/x86/hvm/emulate.c:hvmemul_cache_restore` (`3167-3173`): only called paired with `hvmemul_cache_disable` on `current` while the vCPU is running (serialized by `domain_pause` before `hvm_domain_relinquish_resources`); clean.
  - `xen/arch/x86/hvm/emulate.c:hvmemul_read_cache` (`3175-3205`) and `hvmemul_write_cache` (`3207-3247`): also lack a `cache != NULL` check after `is_hvm_vcpu(v)`, but all attacker-reachable callers run on `current` while alive (`__hvm_copy` via `hvm_copy_from_guest_*`, `guest_walk_tables` via `current`); the only cross-vCPU callers are dom0-only `gdbsx` (`gdbsx.c:37`) and `dump_hwdom_registers` (`keyhandler.c:235`, dom0 only).
  - `xen/arch/x86/hvm/emulate.c:hvmemul_cancel` (`152-164`): invokes `hvmemul_cache_disable(v)`; besides `vlapic_init_sipi_one`, its other callers (`hvm_set_info_guest`, `hvm_load_cpu_ctxt`, `arch_set_info_hvm_guest`, `arch_do_domctl` XSAVE) are either `VCPUOP_initialise` on a live domain or dom0-only `domctl`s.
  - `xen/arch/x86/hvm/hvm.c:hvm_vcpu_destroy` (`1666-1685`) and `hvm_assert_evtchn_irq_tasklet` (`hvm.c:1583-1586`, `irq.c:303-322`): `assert_evtchn_irq_tasklet` is also killed in `hvm_vcpu_destroy` (`1679`) rather than `hvm_domain_relinquish_resources`, but `hvm_assert_evtchn_irq` only touches `vlapic` (destroyed after line 1679 at line 1682), `vcpu_kick`, or `d->arch.hvm.irq` (freed in `hvm_domain_destroy` after `arch_vcpu_destroy`), not `hvm_io.cache`.
  - `xen/arch/x86/hvm/viridian/viridian.c:viridian_domain_deinit` (`526-540`) and `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_domain_relinquish_resources` (`191-200`): nested HVM is off by default; Viridian teardown only affects live vCPU exits which `domain_pause` already stops.

### Optional features / modes / parameters and Qubes defaults
- **Virtualization mode (`pvh` / `hvm`)**: Qubes defaults to `pvh` for AppVMs/TemplateVMs without PCI devices and `hvm` for qubes with PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`, `_default_virt_mode`). Guest cannot change `virt_mode`.
- **Emulated LAPIC (`X86_EMU_LAPIC` / `has_vlapic(d)`)**: Enabled by default for both HVM (`XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`) and PVH (`XEN_X86_EMU_LAPIC`) in `tools/libs/light/libxl_x86.c:10-17` (enforced in `xen/arch/x86/domain.c:755-760`). Guest cannot change it.
- **vCPU count (`vcpus`)**: Qubes defaults to `2` vCPUs (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`). Note that even a 1-vCPU guest can trigger `vlapic_ipi` with `APIC_DEST_SELF`, though >= 2 vCPUs allows one vCPU to trigger shutdown while another issues INIT/SIPI. Guest cannot increase vCPU count.
- **XSM**: Disabled (`# CONFIG_XSM is not set` in `r43/xen/.config`); not needed to reach `vlapic_ipi`.

### Ratings
- `defect: high` — Clear teardown-ordering bug (`hvmemul_cache_destroy` frees and NULLs `v->arch.hvm.hvm_io.cache` in `hvm_domain_relinquish_resources` before `vlapic_destroy` kills `vlapic->init_sipi.tasklet`) combined with an unconditional dereference in `hvmemul_cache_disable`, leading directly to a Ring-0 NULL dereference (host panic) or xenheap UAF write.
- `trigger under Qubes defaults: medium` — Reachable from every default PVH and HVM qube with no optional features enabled, and the guest can trigger both LAPIC INIT/SIPI writes and domain shutdown/crash, but overlapping `vlapic_init_sipi_action` with `hvm_domain_relinquish_resources` requires winning an SMP timing race between `do_tasklet` and dom0 `domain_kill`.

---

## LEAD X43-0016-02 | xen/arch/x86/hvm/emulate.c:3228 | hvmemul_write_cache overwrites previously cached entries on multi-chunk partial miss

### Path from the attacker to the line
1. **Guest entry point (HVM or PVH qube):** guest executes an instruction that triggers HVM instruction emulation (e.g., MMIO exit -> `handle_mmio` -> `hvm_emulate_one_insn` -> `hvm_emulate_one` -> `_hvm_emulate_one` at `xen/arch/x86/hvm/emulate.c:2768-2796`, which enables the per-vCPU cache by setting `hvio->cache->num_ents = 0` at `emulate.c:2786`).
2. **First read caches an <= 8-byte entry:** during the same instruction, either `guest_walk_tables` (`xen/arch/x86/mm/guest_walk.c:130-133,165-168,265-268,354-357`) caches an 8-byte guest PTE at physical address `G`, or an earlier `__hvm_copy` read (`xen/arch/x86/hvm/hvm.c:3407-3414`) caches `(G, 8)`.
3. **Second read (> 8 bytes) overlaps `G` plus an uncached adjacent chunk:** later in the same instruction (or on MMIO replay), an emulated read of > 8 bytes (e.g., 16-byte instruction prefetch at `emulate.c:3047`, or a 16/32/64-byte SIMD/AVX/`MOVDIR64B` read via `hvmemul_read` -> `linear_read` -> `hvm_copy_from_guest_linear` -> `__hvm_copy` at `hvm.c:3407`) calls `hvmemul_read_cache(v, G, buf, count)` (`emulate.c:3175-3205`).
4. `hvmemul_read_cache` (`emulate.c:3185-3195`) hits `(G, 8)` on chunk 1, misses `(G + 8, 8)` on chunk 2, and returns `false`.
5. `__hvm_copy` (`hvm.c:3406-3415`) maps the guest page, re-reads all `count` bytes from live guest memory via `memcpy(buf, p, count)`, and calls `hvmemul_write_cache(v, G, buf, count)` (`emulate.c:3207-3247`), which splits back into `(G, 8)` and `(G + 8, 8)` and overwrites the existing `(G, 8)` cache slot at `emulate.c:3228-3233`.

### What the attacker controls and what goes wrong
A multi-vCPU HVM or PVH guest controls its own page-table layout, memory contents, and instruction stream (so a > 8-byte read overlaps a previously cached 8-byte entry such as a PTE, followed by an uncached adjacent 8-byte qword), while a second vCPU concurrently modifies physical address `G` between the first read and the > 8-byte read.

`hvmemul_read_cache` (`emulate.c:3185-3195`) returns `false` as soon as any sub-chunk misses, and `hvmemul_write_cache` (`emulate.c:3217-3233`) unconditionally overwrites matching existing entries:

```c
    while ( size > sizeof(cache->ents->data) )
    {
        i = gpa & (sizeof(cache->ents->data) - 1)
            ? -gpa & (sizeof(cache->ents->data) - 1)
            : sizeof(cache->ents->data);
        hvmemul_write_cache(v, gpa, buffer, i);
        gpa += i;
        buffer += i;
        size -= i;
    }

    for ( i = 0; i < cache->num_ents; ++i )
        if ( cache->ents[i].gpa == gpa && cache->ents[i].size == size )
        {
            memcpy(&cache->ents[i].data, buffer, size);
            return;
        }
```

The overwrite branch (`3228-3233`) exists so `guest_walk_tables` (`guest_walk.c:474,482,491,498`) can refresh cached PTEs after Xen itself sets A/D bits, not so `__hvm_copy` can overwrite previously cached bytes with newer guest-mutated RAM.

Consequences:
- **`shown` — Double fetch and replay-cache consistency break:** The > 8-byte read fetches live guest memory for the already-cached sub-chunk `(G, 8)` and overwrites `cache->ents[i].data` with the mutated value, so subsequent accesses and MMIO replay passes observe the mutated value (e.g., a different PTE) instead of the first-pass snapshot that `hvmemul_cache` (`emulate.h:106-112`) is required to preserve.
- **`shown` — Debug-build assertion failure (`ASSERT_UNREACHABLE` / `ASSERT`):** If the overwritten cached PTE changes a page from RAM to MMIO (or changes layout) between pass 1 and replay of an access spanning RAM and MMIO, `hvmemul_phys_mmio_access` (`emulate.c:1034-1037,1055,1064`) can be entered with `offset < cache->skip` (triggering `ASSERT_UNREACHABLE()` at `emulate.c:1036`) or mismatched `offset`/`cache->size` (`ASSERT` at `1055`/`1064`), crashing a `CONFIG_DEBUG=y` hypervisor.
- **`shown` — Contained in Qubes OS release builds (`# CONFIG_DEBUG is not set`):** In release builds, `ASSERT`/`ASSERT_UNREACHABLE` compile out, `hvmemul_phys_mmio_access` enforces `offset + size > cache->space` (`1027`), `offset < cache->skip` (`1034`), and write-replay `memcmp` mismatch -> `domain_crash(current->domain)` (`1059-1060`), and `hvmemul_find_mmio_cache` zeroes `cache->buffer` (`1133`). Thus on Qubes release builds the effect is limited to inconsistent guest emulation, `X86EMUL_UNHANDLEABLE`, or crashing only the calling guest's own domain (no host crash, OOB access, or cross-domain impact).

### Preconditions under Qubes defaults and unknowns
- Domain type: any multi-vCPU HVM or PVH qube (Qubes default is 2 vCPUs).
- Config: `CONFIG_HVM=y` (enabled in `r43/xen/.config`), `# CONFIG_DEBUG is not set` (release build in Qubes OS 4.3, so host panic via `ASSERT_UNREACHABLE` does **not** occur on Qubes defaults).
- Unknown: whether any other emulated instruction path outside `hvmemul_phys_mmio_access` in `r43` relies on `hvmemul_cache` immutability for a release-build safety check rather than only debug `ASSERT`s and guest-internal consistency (none found in chunk `2920-3257` or `hvmemul_phys_mmio_access` / `hvmemul_linear_mmio_access`).

### Decisive observation for a lab test
On a debug Xen build (`CONFIG_DEBUG=y`), run a 2-vCPU HVM or PVH guest where vCPU 0 triggers an emulated MMIO instruction whose first pass caches a PTE at `G` and whose > 8-byte read overlaps `G` plus an uncached qword `G + 8` while vCPU 1 flips the PTE at `G` between RAM and MMIO; observe `Assertion ... failed` / `ASSERT_UNREACHABLE` in `hvmemul_phys_mmio_access` (`emulate.c:1036`, `1055`, or `1064`) or mismatched replay data in `hvmemul_read_cache`. On a Qubes release build, observe `X86EMUL_UNHANDLEABLE` or self-domain crash without host impact.

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes`): `git log -L :hvmemul_write_cache:xen/arch/x86/hvm/emulate.c` shows the last touch was `8e85181cf8` (`x86/mm: use cache in guest_walk_tables()`); the overwrite behavior is **unfixed** in newest upstream (`emulate.c:3147-3187`).
- `xsa-history.tsv`: no XSA covers `hvmemul_write_cache` overwrite on partial miss.
- Tracker (`/srv/qubes-lab/tracker`): grep for `hvmemul_write_cache` found that `r44` finder lane `XF44-0033` (`/srv/qubes-lab/tracker/work/XF44-0033/FINDINGS.md`, `LEAD X44-0033-01` at `emulate.c:3166`) already recorded this exact defect and verifier lane `XV-004` (`/srv/qubes-lab/tracker/work/XV-004/VERIFY.md:124-125`) confirmed it as a real replay-consistency defect whose release-build impact is limited to inconsistent guest emulation or self-crash.

### Other tree (`r44`) comparison
`r44` has the exact same code: `r44/xen/arch/x86/hvm/emulate.c:3113-3143` (`hvmemul_read_cache`) and `3145-3185` (`hvmemul_write_cache`) are byte-for-byte identical to `r43/xen/arch/x86/hvm/emulate.c:3175-3247`.

### Variants
- Ran `xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_write_cache -k 15` and `xenidx.py query --tree r43 "overwrite existing emulation cache entry on partial miss causing double fetch" -k 15`.
- Checked hits:
  - `xen/arch/x86/hvm/emulate.c:hvmemul_read_cache` (`3175-3205`): direct partner in the same bug (all-or-nothing return `false` on multi-chunk partial miss, causing `__hvm_copy` to re-fetch and overwrite cached chunks). Also exact `(gpa, size)` matching means an overlapping read of a different size (e.g., 4 bytes inside a cached 8-byte entry) misses the cache and inserts a second entry rather than serving from the cached 8-byte entry.
  - `xen/arch/x86/hvm/emulate.c:hvmemul_find_mmio_cache` (`1103-1141`) and `hvmemul_phys_mmio_access` (`1011-1093`): MMIO cache does not overwrite existing entries on mismatch; on write mismatch it crashes the calling domain (`1059-1060`), and on read it returns the previously cached chunk.
  - `xen/arch/x86/hvm/emulate.c:hvmemul_insn_fetch` (`1422-1466`): only populates `insn_buf` beyond `insn_buf_bytes` on a miss and does not overwrite previously cached instruction bytes across replay (`hvio->mmio_insn` preserves the bytes across retry).
  - `xen/arch/x86/hvm/emulate.c:hvmemul_cache_op` (`2434-2504`), `hvmemul_write` (`1468-1514`), `linear_write` (`1320-1375`), `hvmemul_rmw` (`1516-1567`): none write into `hvmemul_cache`.

### Optional features / modes / parameters and Qubes defaults
- **Virtualization mode (`pvh` / `hvm`)**: Qubes defaults to `pvh` (AppVMs) and `hvm` (PCI-passthrough/HVM qubes) (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`). Guest cannot change it.
- **vCPU count (`vcpus`)**: Qubes defaults to `2` vCPUs (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`), sufficient for a second vCPU to race RAM/PTE modification. Guest cannot increase vCPU count.
- **Xen debug build (`CONFIG_DEBUG`)**: Off in Qubes OS 4.3 (`# CONFIG_DEBUG is not set` in `r43/xen/.config`); guest cannot change it. Without `CONFIG_DEBUG=y`, `ASSERT_UNREACHABLE()`/`ASSERT()` in `hvmemul_phys_mmio_access` compile out.

### Ratings
- `defect: medium` — Real defect in `hvmemul_write_cache` / `hvmemul_read_cache` that breaks the single-observation replay-cache invariant on > 8-byte partial misses and reaches `ASSERT_UNREACHABLE()`/`ASSERT()` in debug builds, though release builds maintain buffer bounds without Xen memory corruption.
- `trigger under Qubes defaults: low` — For host/cross-domain security impact under Qubes OS release defaults (`# CONFIG_DEBUG is not set`), no host crash or memory corruption occurs (at worst inconsistent guest emulation or self-crash of the calling guest); hitting the `ASSERT_UNREACHABLE()` host crash requires a non-default debug Xen build.
