# Findings - X44-0339

No attacker-reachable security vulnerabilities were found in chunk `X44-0339` (`xen/arch/x86/setup.c:1-1129`, 29 functions, tree `r44`). None of the 29 functions are reachable by an HVM or PVH qube, a PV64 stub domain, or a PCI-passthrough driver domain under Qubes OS defaults (27 functions are strictly boot-only; 2 functions, `srat_detect_node()` and `xen_msr_s_cet_value()`, are also reachable post-boot solely through `XSM_PRIV`-gated dom0 hypercalls and are moved `BOOT -> D0` in `CLASS.md`).

Two clear boot-time memory-safety defects in `xen/arch/x86/setup.c` (reachable only via trusted bootloader or firmware inputs during early host boot) are recorded below as `code-note` leads, not security issues under the Qubes OS threat model.

---

## LEAD X44-0339-01 | xen/arch/x86/setup.c:312 | code-note: multiboot_fill_boot_info() leaves bi->nr_modules unclamped above MAX_NR_BOOTMODS, causing out-of-bounds read/write in early_microcode_load()

- **Classification:** `code-note` (clear memory-safety defect; not a security issue under the Qubes OS threat model because `mbi->mods_count` comes solely from the trusted host bootloader during early boot before any domain runs).
- **Ratings:**
  - `defect: medium` — Guaranteed out-of-bounds read past `xen_boot_info.mods[MAX_NR_BOOTMODS + 1]` in `.init.data` (and conditional out-of-bounds write under `ucode=<N>` / `ucode=-1`) when more than `MAX_NR_BOOTMODS + 1` (64) multiboot modules are passed. Regression introduced in Xen 4.20+ when `early_microcode_init(bi)` moved ahead of the `bi->nr_modules` clamp.
  - `trigger under Qubes defaults: low` — Qubes OS boots Xen with `ucode=scan` by default (`qubes-anaconda/qubesos.conf:56`) and `CONFIG_MICROCODE_LOADING=y`, so `early_microcode_load(bi)` iterates `0 .. bi->nr_modules - 1`. However, normal Qubes boots pass only 2 multiboot modules (dom0 kernel and initramfs), far below the 65+ modules required to index past `bi->mods[63]`.
- **Confidence:** `high` — Direct source proof across `setup.c`, `bootinfo.h`, `reloc.c`, and `microcode/core.c`; exact introducing commit (`365f408339`) confirmed in upstream git history.

### Defect description

`struct boot_info` defines `mods` with `MAX_NR_BOOTMODS + 1` = 64 entries (`xen/arch/x86/include/asm/bootinfo.h:17,35`), indices `0..63`, followed directly by `struct boot_domain domains[MAX_NR_BOOTDOMS]`:

```c
#define MAX_NR_BOOTMODS 63
...
struct boot_info {
    ...
    unsigned int nr_modules;
    struct boot_module mods[MAX_NR_BOOTMODS + 1];
    struct boot_domain domains[MAX_NR_BOOTDOMS];
};
```

In `multiboot_fill_boot_info()` (`xen/arch/x86/setup.c:305-363`), line 312 stores the raw bootloader count without clamping, even though the population loop at line 335 stops at `MAX_NR_BOOTMODS` and writes `BOOTMOD_XEN` at `bi->mods[i]` (`i <= 63`):

```c
    if ( mbi->flags & MBI_MODULES )
        bi->nr_modules = mbi->mods_count;
...
    for ( i = 0; i < MAX_NR_BOOTMODS && i < bi->nr_modules; i++ )
    {
        ...
    }

    /* Variable 'i' should be one entry past the last module. */
    bi->mods[i].kind = BOOTMOD_XEN;
```

Neither Multiboot1 nor Multiboot2 relocation in `xen/arch/x86/boot/reloc.c:155,208,220` caps `mbi->mods_count` to `MAX_NR_BOOTMODS`. `__start_xen()` defers truncating `bi->nr_modules` until line 1317-1324 so that a warning can be printed after the console comes up:

```c
    /* Check that we don't have a silly number of modules. */
    if ( bi->nr_modules > MAX_NR_BOOTMODS )
    {
        bi->nr_modules = MAX_NR_BOOTMODS;
        printk("Excessive boot modules - using the first %u only\n",
               bi->nr_modules);
    }
```

However, commit `365f408339` ("x86/boot: Load microcode much earlier on boot") moved `early_microcode_init(bi)` to `xen/arch/x86/setup.c:1246`, **before** line 1317-1324 clamps `bi->nr_modules`. Inside `early_microcode_load(bi)` (`xen/arch/x86/cpu/microcode/core.c:765-913`):

1. **Under `ucode=scan` (`opt_scan == true`, `core.c:784-795`):**
   ```c
   for ( idx = 0; idx < bi->nr_modules; ++idx )
   {
       const struct boot_module *bm = &bi->mods[idx];

       if ( bm->kind != BOOTMOD_UNKNOWN && bm->kind != BOOTMOD_RAMDISK )
           continue;

       size = bm->size;
       data = bootstrap_map_bm(bm);
   ```
   When `mbi->mods_count >= 65` and no matching microcode CPIO is found in `mods[0..62]` (`mods[63]` has `kind == BOOTMOD_XEN`), iterations `idx = 64 .. bi->nr_modules - 1` read `&bi->mods[idx]` out of bounds past `xen_boot_info.mods[64]`, stepping across `xen_boot_info.domains[0]` and subsequent `.init.data` globals (or into unmapped memory for a large `mods_count`). If any out-of-bounds 32-bit `kind` slot equals `BOOTMOD_UNKNOWN` (7) or `BOOTMOD_RAMDISK` (3), it also passes out-of-bounds `bm->start` and `bm->size` to `bootstrap_map_bm()` and `find_cpio_data()`.

2. **Under `ucode=<N>` or `ucode=-1` (`opt_mod_idx != 0`, `core.c:830-847`):**
   ```c
   if ( idx < 0 )
       idx += bi->nr_modules;

   if ( idx <= 0 || idx >= bi->nr_modules )
       return -ENODEV;

   if ( bi->mods[idx].kind != BOOTMOD_UNKNOWN )
       return -ENODEV;
   bi->mods[idx].kind = BOOTMOD_MICROCODE;
   ```
   When `mbi->mods_count >= 65` and `ucode=-1` (or `ucode=64`..`mbi->mods_count - 1`), `idx >= 64` passes the bounds check against the unclamped `bi->nr_modules`, performs an out-of-bounds read of `bi->mods[idx].kind`, and whenever that word equals `BOOTMOD_UNKNOWN` (7) performs an out-of-bounds write `bi->mods[idx].kind = BOOTMOD_MICROCODE` (6) before mapping out-of-bounds `start`/`size` via `bootstrap_map_bm()`.

Clamping `bi->nr_modules` (or tracking the excess count separately for the later warning, or performing the clamp immediately after `console_init_preirq()` before `early_microcode_init(bi)`) closes the window.

### Path (entry point to defective line)

1. `__start_xen()` (`xen/arch/x86/setup.c:1191`) calls `bi = multiboot_fill_boot_info(mbi, __va(mbi->mods_addr))` (PVH boot at `setup.c:1185` is protected by `BUG_ON(pvh_info->nr_modules >= ARRAY_SIZE(pvh_mbi_mods))` in `pvh-boot.c:60`; EFI direct boot loads at most 4 modules).
2. `multiboot_fill_boot_info()` (`xen/arch/x86/setup.c:312`) sets `bi->nr_modules = mbi->mods_count` without clamping to `MAX_NR_BOOTMODS` (63), while filling at most `bi->mods[0..62]` and setting `bi->mods[63].kind = BOOTMOD_XEN`.
3. `__start_xen()` (`setup.c:1218`) parses Xen's command line (`ucode=scan` or `ucode=<N>`).
4. `__start_xen()` (`setup.c:1246`) calls `early_microcode_init(bi)` -> `early_microcode_load(bi)` (`xen/arch/x86/cpu/microcode/core.c:960, 784, 830-847`), indexing `bi->mods[idx]` up to `bi->nr_modules - 1` before `__start_xen()` clamps `bi->nr_modules` at `setup.c:1317-1324`.

### Preconditions (with Qubes defaults)

- Multiboot1 or Multiboot2 boot (non-PVH, non-EFI-direct) supplying `mbi->mods_count >= 65` (Qubes defaults pass 2 modules).
- `CONFIG_MICROCODE_LOADING=y` (default `y` in `xen/arch/x86/Kconfig:333`, enabled in Qubes `r44`).
- `ucode=scan` (Qubes default in `qubes-anaconda/qubesos.conf:56`, with no microcode CPIO in `mods[0..62]`) or `ucode=-1` / `ucode=<64..mods_count-1>` on Xen's command line, and a CPU where `ucode_ops.load` is non-NULL and `rev != ~0`.

### Duplicate search and other trees

- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen` `HEAD`):** Still present unchanged (`multiboot_fill_boot_info` at `setup.c:312`, `early_microcode_init(bi)` at `setup.c:1262`, clamp at `setup.c:1333`; `early_microcode_load` unchanged in `microcode/core.c`). Introduced by `365f408339` ("x86/boot: Load microcode much earlier on boot").
- **Tree `r43` (Xen 4.19.6):** Not affected. `r43/xen/arch/x86/setup.c:1132-1137` clamps `mbi->mods_count` to `sizeof(module_map) * 8` before `early_microcode_init()` runs at `r43/xen/arch/x86/setup.c:1327`.
- **`xsa-history.tsv`:** No XSA covers this defect (the 9 XSAs touching `xen/arch/x86/setup.c` are XSA-9, 67, 254, 273, 293, 305, 451, 455, 492, none related to `multiboot_fill_boot_info` or `bi->nr_modules`).
- **Tracker (`/srv/qubes-lab/tracker/`):** No existing mention of `multiboot_fill_boot_info` or unclamped `bi->nr_modules`.

### Variant check (`xenidx.py`)

- `xenidx.py similar r44:xen/arch/x86/setup.c:multiboot_fill_boot_info -k 8` and `xenidx.py query --tree r44 "nr_modules exceeds MAX_NR_BOOTMODS array bounds" -k 8`:
  - `next_boot_module_index` (`xen/arch/x86/include/asm/bootinfo.h:47-62`), `free_boot_modules` (`setup.c:394`), `initial_images_nrpages` (`setup.c:365`), `consider_modules` (`setup.c:692`), `xsm_multiboot_init`: all run strictly after `setup.c:1317-1324` has clamped `bi->nr_modules <= MAX_NR_BOOTMODS`.
  - `microcode_init_cache` (`microcode/core.c:701`, `presmp_initcall`): runs after the clamp, though if `early_microcode_load()` previously found a match at an OOB `idx >= 64` it would store `early_mod_idx = idx` and `microcode_init_cache()` would index `bi->mods[early_mod_idx]` OOB as well.

---

## LEAD X44-0339-02 | xen/arch/x86/setup.c:562 | code-note: move_memory() passes disjoint virtual aliases with d > s to memmove() and iterates chunks forward, corrupting overlapping physical module moves

- **Classification:** `code-note` (clear memory-safety / data-corruption defect; not a security issue under the Qubes OS threat model because `move_memory()` runs strictly during early boot on trusted bootloader/UEFI-loaded modules before any domain exists).
- **Ratings:**
  - `defect: medium` — Silent corruption of relocated boot module memory (such as the dom0 bzImage kernel or a large initrd) in two distinct overlapping-move cases, plus 32-bit `unsigned int` size narrowing and overflow.
  - `trigger under Qubes defaults: low` — Qubes OS uses UEFI boot (`xen_phys_start != 0`, skipping `move_xen()`) and a compressed Linux dom0 bzImage kernel (`bm->arch.headroom > 0`), and UEFI E820 RAM regions commonly end at non-2 MiB boundaries; however, triggering Case 1 requires firmware `AllocatePages(AllocateMaxAddress)` to place `mods[0]` straddling a 2 MiB-rounded-down E820 RAM boundary `e`, and triggering Case 2 requires a boot module larger than 504 MiB (typical Qubes initramfs images are ~30-60 MiB).
- **Confidence:** `high` — Directly verified in `setup.c:490-570,1553-1622`, `xen/arch/x86/string.c:10-28`, `xen/Makefile:399` (`-fno-builtin`), `xen/arch/x86/bzimage.c:73-104`, and `xen/common/efi/boot.c:882`.

### Defect description

`move_memory(uint64_t dst, uint64_t src, unsigned int size)` (`xen/arch/x86/setup.c:533-570`) relocates boot modules during `SYS_STATE_early_boot` by mapping `src` and `dst` through `bootstrap_map_addr()` (`setup.c:490-521`) and calling `memmove(d, s, sz)`:

```c
static void __init move_memory(
    uint64_t dst, uint64_t src, unsigned int size)
{
    unsigned int blksz = BOOTSTRAP_MAP_LIMIT - BOOTSTRAP_MAP_BASE;
    unsigned int mask = (1L << L2_PAGETABLE_SHIFT) - 1;

    if ( src + size > BOOTSTRAP_MAP_BASE )
        blksz >>= 1;

    while ( size )
    {
        unsigned int soffs = src & mask;
        unsigned int doffs = dst & mask;
        unsigned int sz;
        void *d, *s;

        sz = max(soffs, doffs);
        sz = min(sz + size, blksz) - sz;

        s = bootstrap_map_addr(src, src + sz);
        d = bootstrap_map_addr(dst, dst + sz);

        memmove(d, s, sz);

        dst += sz;
        src += sz;
        size -= sz;

        bootstrap_map_addr(0, 0);
    }
}
```

Because `move_memory()` runs strictly while `system_state == SYS_STATE_early_boot` (`setup.c:1616`, before `setup.c:1939` sets `SYS_STATE_boot`), `bootstrap_map_addr()` maps `s` first starting at `BOOTSTRAP_MAP_BASE` (`16 MiB`) and advances `map_cur` past the 2 MiB-rounded end of `s`, then maps `d` at the new `map_cur`. Consequently, **virtual `d >= s + sz > s` always holds**, regardless of whether physical `dst < src` or physical `dst > src`.

`xen/arch/x86/string.c:10-28` (`CFLAGS += -fno-builtin` in `xen/Makefile:399`) decides copy direction strictly by comparing the virtual pointers:

```c
    if ( dest < src )
        /* Depends on Xen's implementation operating forwards. */
        return (memcpy)(dest, src, n);

    asm volatile (
        "   std         ; "
        "   rep movsb   ; "
        "   cld           "
        ...
```

This creates two overlapping-copy memory-corruption defects (plus a 32-bit size truncation/overflow):

1. **Downward overlapping copy (`dst < src < dst + sz`) corrupted even for small single-chunk modules:**
   Because virtual `d > s` always holds, `memmove(d, s, sz)` always copies backwards (from offset `sz - 1` down to `0`). When physical `dst < src < dst + sz`, writing `d[k]` writes physical `dst + k`, which overwrites unread source bytes `s[k - (src - dst)]` before the backward copy reaches them.
   This condition is reachable from the sole caller (`__start_xen()` at `setup.c:1600-1619`):
   ```c
        end = consider_modules(s, e, size, bi->mods,
                               bi->nr_modules + relocated, j);
        ...
        if ( s < end && (bm->arch.headroom || (end - size) > bm->start) )
        {
            move_memory(end - size + bm->arch.headroom, bm->start, bm->size);
   ```
   - `consider_modules(..., this_mod = j)` skips module `j` itself (`setup.c:706`), so `[end - size, end)` can overlap `[bm->start, bm->start + bm->size)`.
   - For `j == 0` (the dom0 Linux bzImage kernel), `bm->arch.headroom` is non-zero (`bzimage_headroom()`, `bzimage.c:73-104`), bypassing the `(end - size) > bm->start` upward-only guard.
   - At `setup.c:1563`, `e = (boot_e820.map[i].addr + boot_e820.map[i].size) & ~mask` rounds `e` down to a 2 MiB boundary. When `xen_phys_start` is already non-zero (standard on UEFI boot, inhibiting `move_xen()`, or after Xen relocated into a higher region) and the bootloader/UEFI firmware placed `mods[0]` (`efi/boot.c:882` allocates top-down at 4 KiB granularity via `AllocatePages(AllocateMaxAddress)`) so that `bm->start < e < bm->start + bm->size` (for example, E820 RAM ending at `0x7fffe000` -> `e = 0x7fe00000`, with a 16 MiB kernel at `0x7ef00000..0x7ff00000`), `consider_modules()` returns `end = e`, giving `dst = e - PAGE_ALIGN(bm->size) = 0x7ee00000 < src = 0x7ef00000 < dst + 16 MiB = 0x7fe00000`. `move_memory()` maps `s` at `0x1100000`, `d` at `0x2200000`, and copies backwards, corrupting the overlapping 15 MiB of the dom0 kernel.

2. **Multi-chunk upward overlapping copy (`src < dst < src + size`, `size > 504 MiB`) corrupted across chunks:**
   When `src + size > BOOTSTRAP_MAP_BASE`, `blksz` is halved to `(1 GiB - 16 MiB) / 2 = 504 MiB` (`0x1f800000`). The outer `while ( size )` loop always advances forward (`dst += sz; src += sz; size -= sz`). If a boot module larger than 504 MiB is relocated upward within its E820 region with `src < dst < src + size` (e.g., `src = 0x20000000`, `dst = 0x21000000`, `size = 600 MiB`), chunk 1 copies `[0x20000000, 0x3f800000)` into `[0x21000000, 0x40800000)`, overwriting physical `[0x3f800000, 0x40800000)` before chunk 2 reads `[0x3f800000, 0x45800000)`.

3. **Secondary 32-bit size narrowing and overflow:**
   `move_memory()` accepts `unsigned int size`, narrowing 64-bit `paddr_t bm->size` (`xen/include/xen/bootfdt.h:148`). In addition, `sz = max(soffs, doffs); sz = min(sz + size, blksz) - sz;` (`setup.c:556-557`) overflows 32-bit `unsigned int` if `size > UINT_MAX - (2 MiB - 1)` (`0xffe00000`), wrapping `sz + size` below `blksz` and underflowing `sz` to ~4 GiB, which makes `bootstrap_map_addr()` return `NULL` and `memmove()` dereference `NULL`.

Fixing `move_memory()` requires choosing copy direction and chunk order from the **physical** addresses (`dst < src` -> forward chunks + forward `memcpy`; `dst > src` -> backward chunks from end to start + backward copy, or mapping `d` before `s` when `dst < src`), and widening `size` to `paddr_t`/`size_t`.

### Path (entry point to defective line)

1. `__start_xen()` (`xen/arch/x86/setup.c:1521`): computes `bi->mods[0].arch.headroom = bzimage_headroom(...)` (non-zero for a compressed dom0 Linux bzImage).
2. `__start_xen()` (`setup.c:1553-1616`): walks `boot_e820` regions backwards with 2 MiB-rounded-down upper limit `e`, calls `consider_modules(s, e, size, bi->mods, bi->nr_modules + relocated, j)` (`setup.c:1608`, ignoring `this_mod = j`), checks `s < end && (bm->arch.headroom || (end - size) > bm->start)` (`setup.c:1614`), and calls `move_memory(end - size + bm->arch.headroom, bm->start, bm->size)` (`setup.c:1616`).
3. `move_memory()` (`setup.c:533-570`): calls `s = bootstrap_map_addr(src, src + sz)` (`setup.c:559`), then `d = bootstrap_map_addr(dst, dst + sz)` (`setup.c:560`), then `memmove(d, s, sz)` (`setup.c:562`) inside a forward-stepping `while ( size )` loop.

### Preconditions (with Qubes defaults)

- Host boot in `SYS_STATE_early_boot` (always true during module relocation in `__start_xen()`).
- Case 1: Dom0 kernel is a compressed bzImage (`bm->arch.headroom > 0`, true on Qubes OS) and bootloader/UEFI places `mods[0]` straddling a 2 MiB-rounded-down E820 RAM region end `e` (or any boundary where `end - PAGE_ALIGN(bm->size) < bm->start < end`) with `xen_phys_start != 0` (true on UEFI boot, standard on modern Qubes systems).
- Case 2: Any boot module with `bm->size > 504 MiB` relocated upward into an overlapping range `[dst, dst + size)` (`src < dst < src + size`).

### Duplicate search and other trees

- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen` `HEAD`):** Still present unchanged (`xen/arch/x86/setup.c:533-570`, identical to `r44`).
- **Tree `r43` (Xen 4.19.6):** Affected by the same two bugs (`r43/xen/arch/x86/setup.c:432-472` maps `s` then `d` via `bootstrap_map()`, calls `memmove(d + doffs, s + soffs, sz)` with virtual `d > s`, and advances chunks forward).
- **`xsa-history.tsv`:** No XSA covers `move_memory()`.
- **Tracker (`/srv/qubes-lab/tracker/`):** No existing finding on `move_memory()` (only appeared as a similarity-search hit in `XV-009` and `XV-025`).

### Variant check (`xenidx.py`)

- `xenidx.py similar r44:xen/arch/x86/setup.c:move_memory -k 8` and `xenidx.py query --tree r44 "bootstrap_map_addr memmove overlapping physical memory copy" -k 8`:
  - `tboot_copy_memory` (`xen/arch/x86/tboot.c:78-95`): copies from physical `pa` into a separate Xen virtual buffer `va`, non-overlapping.
  - `copy_mem` (`xen/arch/x86/boot/reloc.c:84-95`): copies into freshly allocated trampoline memory below `ctx->alloc`, non-overlapping.
  - `move_xen` (`xen/arch/x86/setup.c:572-688`): caller explicitly enforces non-overlapping relocation (`end - reloc_size + XEN_IMG_OFFSET >= __pa(_end)` at `setup.c:1588`).
  - No other caller uses `bootstrap_map_addr()` with two simultaneous mappings for `memmove()`.
