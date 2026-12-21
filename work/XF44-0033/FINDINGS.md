# Audit Findings: X44-0033

Chunk: `X44-0033` (`r44`, `xen/arch/x86/hvm/emulate.c:2947-3195`).

## LEAD X44-0033-01 | xen/arch/x86/hvm/emulate.c:3166 | hvmemul_write_cache overwrites previously cached entries on multi-chunk partial miss

### Entry Point and Call Chain
1. An HVM guest with at least 2 vCPUs and a device-model ioreq server (for example `sys-net`, `sys-usb`, or any HVM qube with a stubdom) executes a `> 8`-byte memory-read instruction (such as SSE2 `MOVDQU xmm0, [va]`, 16 bytes) whose operand straddles a RAM page (the first 15 bytes) and an MMIO page served by the device model (the final byte).
2. Hardware EPT/NPT violation on the MMIO page enters `hvm_hap_nested_page_fault` -> `handle_mmio_with_translation` (`xen/arch/x86/hvm/io.c:81`) -> `handle_mmio` (`xen/arch/x86/include/asm/hvm/emulate.h:90`) -> `hvm_emulate_one_insn` (`xen/arch/x86/hvm/io.c:53`) -> `hvm_emulate_one` (`xen/arch/x86/hvm/emulate.c:2829`) -> `_hvm_emulate_one` (`xen/arch/x86/hvm/emulate.c:2731`).
3. `_hvm_emulate_one` enables `hvmemul_cache` (`hvio->cache->num_ents = 0` at `emulate.c:2749`) and invokes `x86_emulate` (`emulate.c:2759`).
4. `x86_emulate` (`xen/arch/x86/x86_emulate/x86_emulate.c:4493,8250`) calls `hvmemul_read` (`emulate.c:1411`) -> `__hvmemul_read` (`emulate.c:1384`) -> `linear_read` (`emulate.c:1256`).
5. `linear_read` splits the 16-byte cross-page access at `emulate.c:1267-1279` and recursively calls `linear_read` for `part1 = 15` bytes on the RAM page -> `hvm_copy_from_guest_linear` (`xen/arch/x86/hvm/hvm.c:3435`) -> `__hvm_copy` (`hvm.c:3328`).
6. Inside `__hvm_copy`:
   - `hvm_translate_get_page` (`hvm.c:3359`) -> `paging_gva_to_gfn` (`hvm.c:3258`) -> `hap_gva_to_gfn_4_levels` -> `guest_walk_tables` (`xen/arch/x86/mm/guest_walk.c:352-358`) reads the 8-byte L1 PTE at `l1gpa` and inserts `(l1gpa, size=8, data=PTE_RAM)` into `hvmemul_cache` via `hvmemul_write_cache` (`guest_walk.c:357`).
   - `__hvm_copy` (`hvm.c:3380`) then calls `hvmemul_read_cache(v, gpa, buf, 15)` (`emulate.c:3113-3143`), where `gpa..gpa+14` overlaps `l1gpa` (for example `gpa = P_pt + 0xff1`, `l1gpa = P_pt + 0xff8` when the L1 page table is self-mapped at `0x1ff000`, so `va = 0x1ffff1`).
   - `hvmemul_read_cache` splits `size = 15` into `(P_pt + 0xff1, 7)` and `(P_pt + 0xff8, 8)`. The first sub-chunk `(P_pt + 0xff1, 7)` misses, so `hvmemul_read_cache` returns `false`.
   - `__hvm_copy` (`hvm.c:3382-3388`) maps the RAM page, copies all 15 bytes fresh from live guest RAM (which vCPU 1 concurrently modified at `P_pt + 0xff8` from `PTE_RAM` to `PTE_NEW`), and calls `hvmemul_write_cache(v, P_pt + 0xff1, buf, 15)` (`emulate.c:3145-3185`).
   - `hvmemul_write_cache` splits into `(P_pt + 0xff1, 7)` and `(P_pt + 0xff8, 8)`, and at `emulate.c:3166-3171` finds the existing entry `(P_pt + 0xff8, 8)` and overwrites it with `PTE_NEW`.
7. `linear_read` then handles `part2 = 1` byte on the MMIO page (`emulate.c:1314`), creating `mmio_cache[0]` with `skip = 15`, `size = 15` (`emulate.c:1158-1159`), and issuing a 1-byte IOREQ (`X86EMUL_RETRY`, `VIO_mmio_completion`) while keeping `hvmemul_cache` enabled (`emulate.c:2780-2785`).
8. When the device model completes the IOREQ, `hvm_do_resume` (`hvm.c:533`) -> `vcpu_ioreq_handle_completion` (`xen/common/ioreq.c:211-239`) sets `vio->req.state = STATE_IORESP_READY` and re-enters `_hvm_emulate_one` (Pass 2) with `hvmemul_cache` still enabled.
9. On Pass 2, `linear_read` replays `part1` (`emulate.c:1295-1299`, since `addr + bytes <= start + cache->skip`), and `guest_walk_tables` (`guest_walk.c:354`) reads the overwritten `PTE_NEW` from `hvmemul_cache` instead of `PTE_RAM`.

### Attacker Control and Defect Details
The guest controls its own page-table mappings (mapping virtual page `0x1ff000` to its own L1 page-table GFN `G_pt` and `0x200000` to an MMIO GFN `G_mmio`), the instruction executed on vCPU 0 (`MOVDQU xmm0, [0x1ffff1]`), and the concurrent memory value written by vCPU 1 to `P_pt + 0xff8` (`PTE_NEW`).

Relevant code in `xen/arch/x86/hvm/emulate.c:3113-3185`:
```c
bool hvmemul_read_cache(const struct vcpu *v, paddr_t gpa,
                        void *buffer, unsigned int size)
{
    const struct hvmemul_cache *cache = v->arch.hvm.hvm_io.cache;
    unsigned int i;

    /* Cache unavailable? */
    if ( !is_hvm_vcpu(v) || cache->num_ents > cache->max_ents )
        return false;

    while ( size > sizeof(cache->ents->data) )
    {
        i = gpa & (sizeof(cache->ents->data) - 1)
            ? -gpa & (sizeof(cache->ents->data) - 1)
            : sizeof(cache->ents->data);
        if ( !hvmemul_read_cache(v, gpa, buffer, i) )
            return false;
        gpa += i;
        buffer += i;
        size -= i;
    }

    for ( i = 0; i < cache->num_ents; ++i )
        if ( cache->ents[i].gpa == gpa && cache->ents[i].size == size )
        {
            memcpy(buffer, &cache->ents[i].data, size);
            return true;
        }

    return false;
}

void hvmemul_write_cache(const struct vcpu *v, paddr_t gpa,
                         const void *buffer, unsigned int size)
{
    struct hvmemul_cache *cache = v->arch.hvm.hvm_io.cache;
    unsigned int i;

    /* Cache unavailable? */
    if ( !is_hvm_vcpu(v) || cache->num_ents > cache->max_ents )
        return;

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
And caller `__hvm_copy` (`xen/arch/x86/hvm/hvm.c:3379-3388`):
```c
        if ( (flags & HVMCOPY_to_guest) ||
             !hvmemul_read_cache(v, gfn_to_gaddr(gfn) | pgoff, buf, count) )
        {
            void *p = __map_domain_page(page) + pgoff;

            if ( !(flags & HVMCOPY_to_guest) )
            {
                memcpy(buf, p, count);
                hvmemul_write_cache(v, gfn_to_gaddr(gfn) | pgoff, buf, count);
            }
```

The overwrite loop at `emulate.c:3166-3171` was intended so `guest_walk_tables` (`guest_walk.c:474,482,491,498`) can update Accessed/Dirty bits on cached PTEs. However, because `hvmemul_read_cache` is all-or-nothing across 8-byte sub-chunks and `hvmemul_write_cache` unconditionally overwrites existing matching `(gpa, size)` entries, any `> 8`-byte `__hvm_copy` read that partially misses re-fetches from live guest RAM and clobbers already-cached entries (such as guest PTEs), breaking the replay-immutability invariant documented in `xen/arch/x86/include/asm/hvm/emulate.h:106-118`.

Consequences of this single defect:
1. `[shown]` In debug builds (`CONFIG_DEBUG=y`), if `PTE_NEW` remaps `0x1ff000` to an MMIO GFN (`p2m_mmio_dm`), Pass 2's `linear_read` for `part1` receives `HVMTRANS_bad_gfn_to_mfn` and calls `hvmemul_linear_mmio_read(..., offset=0)` against `mmio_cache[0]` (`skip=15`), hitting `ASSERT_UNREACHABLE()` at `xen/arch/x86/hvm/emulate.c:1058` and crashing the host.
2. `[shown]` In debug builds (`CONFIG_DEBUG=y`), if `PTE_NEW` is not-present (`0`), Pass 2 returns `X86EMUL_EXCEPTION` (`#PF`) before reaching `hvmemul_do_io`. In `_hvm_emulate_one` (`emulate.c:2763-2778`), `ioreq_needs_completion(&curr->io.req)` returns `false` because `curr->io.req.state` is `STATE_IORESP_READY` (`!= STATE_IOREQ_READY`, `xen/include/xen/ioreq.h:78`), so `_hvm_emulate_one` disables `hvmemul_cache` without clearing `curr->io.req.state`. On the next emulated MMIO/PIO exit, `_hvm_emulate_one` hits `ASSERT(curr->io.req.state == STATE_IOREQ_NONE)` at `xen/arch/x86/hvm/emulate.c:2748` and crashes the host.
3. `[shown]` In release builds (`# CONFIG_DEBUG is not set`, as shipped by Qubes OS), the `ASSERT` checks at `emulate.c:1058` and `emulate.c:2748` are compiled out, so the host does not panic. Instead, Pass 2 returns `X86EMUL_UNHANDLEABLE` (when `PTE_NEW` is MMIO) or `X86EMUL_EXCEPTION` (when `PTE_NEW` is not-present), disables `hvmemul_cache`, and resumes the guest with stale `curr->io.req.state == STATE_IORESP_READY`. On the guest's next MMIO/PIO access, `hvmemul_do_io` (`emulate.c:246-265`) enters `case STATE_IORESP_READY:` and either calls `domain_crash(currd)` (`emulate.c:259`) on field mismatch or returns stale `vio->req.data` if the I/O fields match. No host crash, host memory corruption, or cross-domain access was found on release builds.

### Preconditions Under Qubes Defaults and Unestablished Points
- Domain type: HVM qube with an active device-model ioreq server (`virt_mode=hvm`, e.g., `sys-net`, `sys-usb`, or an HVM AppVM) and at least 2 vCPUs. PVH AppVMs have no QEMU stubdom ioreq server and do not enter `VIO_mmio_completion` / `STATE_IORESP_READY`.
- Kernel/Xen config: `CONFIG_HVM=y`, `CONFIG_IOREQ_SERVER=y`, `# CONFIG_DEBUG is not set` (`r44/xen/.config` and `r43/xen/.config`). XSM is off (`# CONFIG_XSM is not set`).
- Timing: vCPU 1 must overwrite `P_pt + 0xff8` in the window between `guest_walk.c:356` (reading `l1p[0x1ff]`) and `hvm.c:3386` (`memcpy(buf, p, 15)`), which is repeatable in a loop by a guest.
- Unestablished: whether any third-party or future internal caller outside `emulate.c` could trigger a release-build `BUG()` or host memory corruption when `curr->io.req.state == STATE_IORESP_READY` persists across VM entry (all `STATE_IORESP_READY` / `req.state` sites in `r44` were checked and none triggered a release-build host bug).

### Decisive Lab Observation
In an HVM guest with 2 vCPUs backed by a QEMU stubdom (without writing exploit code):
- On a `CONFIG_DEBUG=y` Xen build, running a repeated 16-byte unaligned load straddling a self-mapped L1 page-table RAM page (`0x1ffff1`) and a stubdom-backed MMIO page (`0x200000`) while a second vCPU toggles the L1 PTE at `0x10ff8` between the RAM mapping and either an MMIO mapping or `0` should trigger a Xen assertion failure at `xen/arch/x86/hvm/emulate.c:1058` (`ASSERT_UNREACHABLE()`) or `xen/arch/x86/hvm/emulate.c:2748` (`ASSERT(curr->io.req.state == STATE_IOREQ_NONE)`).
- On a Qubes release Xen build (`# CONFIG_DEBUG is not set`), the same test should produce an `MMIO emulation failed (1)` guest warning from `hvm_dump_emulation_state` (`emulate.c:3050`) followed by `domain_crash` on the next mismatched MMIO/PIO access (or stale `vio->req.data` on a matching access), without crashing the host.

### Duplicate Search
- Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -L :hvmemul_write_cache:xen/arch/x86/hvm/emulate.c` shows `hvmemul_write_cache` and `hvmemul_read_cache` are unchanged since commit `8e85181cf8` ("x86/mm: use cache in guest_walk_tables()") and `2efbc2d446` ("x86/HVM: implement memory read caching for insn emulation"). Not fixed upstream.
- `xsa-history.tsv`: lists `XSA-190`, `XSA-203`, `XSA-239`, `XSA-491`, and `XSA-510` for `xen/arch/x86/hvm/emulate.c`; none relates to `hvmemul_write_cache` overwriting cached entries.
- Tracker grep (`ssh aws`, `/srv/qubes-lab/tracker/`): `grep -rn "hvmemul_write_cache\|hvmemul_read_cache\|hvmemul_cache"` returned no advisory, proof, or prior finding for this defect (only chunk lists, wave logs, and two unrelated crash stack traces for `vioapic` straddle and `msix-desc-free-race`).

### Comparison with r43
`/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/emulate.c` has the exact same `hvmemul_read_cache` (lines 3175-3205) and `hvmemul_write_cache` (lines 3207-3247) code, byte-for-byte identical to `r44`.

### Variants Checked
Ran:
- `xenidx.py similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_write_cache -k 12`
- `xenidx.py query --tree r44 "cache overwrites previously cached guest memory or page table entry on partial miss during instruction replay" -k 12`

Hits inspected:
- `xen/arch/x86/hvm/emulate.c:hvmemul_read_cache` (3113-3143): read half of the same defect (`size > 8` partial miss returns `false`, causing `__hvm_copy` to re-fetch and call `hvmemul_write_cache`).
- `xen/arch/x86/include/asm/hvm/emulate.h:hvmemul_read_cache` / `hvmemul_write_cache` (140-144): `!CONFIG_HVM` no-op stubs (not built).
- `xen/arch/x86/hvm/emulate.c:hvmemul_phys_mmio_access` (1033-1115) and `hvmemul_find_mmio_cache` (1125-1163): separate MMIO result cache; checks `offset < cache->size` without overwriting existing entries (reads from cache or calls `domain_crash` on write mismatch) and bounds-checks `offset + size <= cache->space` and `offset >= cache->skip` (where Pass 2 of this lead hits `ASSERT_UNREACHABLE()` at line 1058).
- `xen/arch/x86/hvm/emulate.c:hvmemul_cache_init` (3056-3093), `hvmemul_cache_disable` (3095-3103), `hvmemul_cache_restore` (3105-3111), `hvmemul_cache_op` (2441-2511), `hvmemul_write` (1475-1521): no replay-cache overwrite pattern.
- `xen/arch/x86/hvm/svm/svm.c:svm_vmexit_do_invalidate_cache`, `xen/arch/x86/pv/mm.h:paging_cmpxchg_guest_entry`, `paging_write_guest_entry`, `xen/arch/x86/hvm/mtrr.c:memory_type_changed`, `xen/arch/x86/mm.c:put_old_guest_table`: unrelated CPU cache/PTE update helpers.

### Optional Features, Modes, and Qubes Defaults
- `virt_mode` (`hvm` with QEMU device-model ioreq server): default `"hvm"` for any qube with assigned PCI devices (`sys-net`, `sys-usb`) and `"pvh"` for regular AppVMs (`qubes-core-admin/qubes/vm/qubesvm.py:261-268,840-848`); HVM qubes use `stubdom-linux` (`qubes-core-admin/templates/libvirt/xen.xml:38-48,195-200`). Guest cannot change this.
- `vcpus`: default `2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`, `default_with_template("vcpus", 2, active=False)`). Guest cannot change this.
- `SSE2` (`MOVDQU`): mandatory in x86-64 with `<cpu mode='host-passthrough'>` (`qubes-core-admin/templates/libvirt/xen.xml:24`). Guest can always execute `MOVDQU`.
- `CONFIG_HVM=y`, `CONFIG_IOREQ_SERVER=y`: enabled in `qubes-vmm-xen/config` (`r44/xen/.config` and `r43/xen/.config`). Guest cannot change this.
- `CONFIG_DEBUG`: disabled (`# CONFIG_DEBUG is not set`) in `qubes-vmm-xen/config` (`r44/xen/.config` and `r43/xen/.config`). Guest cannot change this.

### Ratings
- `defect: high` — `hvmemul_write_cache` (`emulate.c:3166-3171`) unconditionally overwrites already-cached entries when `__hvm_copy` writes back a `> 8`-byte partial miss, directly breaking the core immutability invariant of `hvmemul_cache` and leaving stale `STATE_IORESP_READY` across VM entry (and hitting host `ASSERT` panics in `CONFIG_DEBUG=y` builds).
- `trigger under Qubes defaults: high` — any default HVM qube with PCI passthrough or a stubdom (`sys-net`, `sys-usb`, HVM AppVMs: `virt_mode=hvm`, `vcpus=2`, SSE2 `MOVDQU`) can reach `hvmemul_write_cache` with the required inputs and trigger the overwrite and stale `STATE_IORESP_READY` state; however, because Qubes ships release builds (`# CONFIG_DEBUG is not set`), the host-crash assertions at `emulate.c:1058` and `emulate.c:2748` are compiled out, limiting the demonstrated release-build consequence under Qubes defaults to guest-local emulation state corruption and self-`domain_crash(currd)` at `emulate.c:259` rather than a host crash or breakout.
