# Findings - X44-0370

No guest-reachable security vulnerabilities were found in chunk `X44-0370` (`xen/drivers/acpi/apei/apei-base.c`, `apei-internal.h`, and `apei-io.c`). All 30 functions are reached only at early boot (`erst_init()`), during fatal hardware Machine Check panic logging (`erst_write()` via `mc_panic()` / `mce_delayed_action()`), or are not built (`apei_exec_run_optional`). None accept any input from HVM/PVH qubes, PV64 stub domains, or PCI-passthrough driver domains.

Four clear memory-safety defects reachable from trusted firmware ACPI ERST tables (at boot or during fatal MCE panic logging) were identified and are documented below as `code-note` leads (not security issues under the Qubes OS threat model).

## LEAD X44-0370-01 | xen/drivers/acpi/apei/apei-io.c:235 | code-note: apei_read_mem and apei_write_mem pass bit width as byte size to __apei_ioremap_fast and dereference NULL without checking

**Classification:** `code-note` (not security; boot and fatal hardware MCE panic path on trusted firmware ACPI ERST tables only).

**Affected functions:** `apei_read_mem()` (`xen/drivers/acpi/apei/apei-io.c:230-256`, line `235`) and `apei_write_mem()` (`xen/drivers/acpi/apei/apei-io.c:258-285`, line `263`).

**Defect description:**
`apei_pre_map_gar()` (`apei-io.c:205`) pre-maps each `ACPI_ADR_SPACE_SYSTEM_MEMORY` Generic Address Register (GAR) using its byte width (`reg->bit_width / 8`), and `apei_post_unmap_gar()` (`apei-io.c:225`) likewise passes `reg->bit_width / 8`. In contrast, `apei_read()` (`apei-io.c:301`) and `apei_write()` (`apei-io.c:320`) pass `reg->bit_width` (in bits: `8`, `16`, `32`, or `64`) as `width` to `apei_read_mem()` and `apei_write_mem()`, which pass `width` directly as the byte `size` argument to `__apei_ioremap_fast(paddr, width)` and then unconditionally dereference `addr` (and `addr + 4` for 64-bit) without checking for `NULL`:

```c
/* xen/drivers/acpi/apei/apei-io.c:230-255 */
static int apei_read_mem(u64 paddr, u64 *val, u32 width)
{
	void __iomem *addr;
	u64 tmpval;

	addr = __apei_ioremap_fast(paddr, width);
	switch (width) {
	case 8:
		*val = readb(addr);
		break;
	case 16:
		*val = readw(addr);
		break;
	case 32:
		*val = readl(addr);
		break;
	case 64:
		tmpval = (u64)readl(addr);
		tmpval |= ((u64)readl(addr+4)) << 32;
		*val = tmpval;
		break;
	default:
		return -EINVAL;
	}

	return 0;
}
```

The identical pattern appears in `apei_write_mem()` at `apei-io.c:263-282` (`addr = __apei_ioremap_fast(paddr, width);` followed by unchecked `writeb`/`writew`/`writel`).

For any valid, ACPI-spec-compliant `SYSTEM_MEMORY` ERST GAR placed near the end of a 4 KiB page such that `(paddr & (PAGE_SIZE - 1)) > PAGE_SIZE - width` (for example, an aligned 64-bit register at page offset `0xfc8..0xff8`, 32-bit at `0xfe4..0xffc`, 16-bit at `0xff2..0xffe`, or 8-bit at `0xff9..0xfff`), `apei_pre_map_gar()` maps the single page containing `[paddr, paddr + width/8)` (`map->paddr = paddr & PAGE_MASK`, `map->size = 0x1000`). On read or write, `__apei_find_iomap(paddr, width)` checks `map->paddr + map->size >= paddr + width`, which fails because `paddr + width` crosses into the next page even though the actual `width / 8`-byte register lies entirely inside the mapped page. `__apei_ioremap_fast()` therefore returns `NULL`, and `apei_read_mem()` / `apei_write_mem()` immediately dereference `NULL` (and `(void *)4` for 64-bit). Because `l1_bootmap[0]` is zero during early boot (`xen/arch/x86/boot/head.S:670-678`) and `zap_low_mappings()` (`xen/arch/x86/x86_64/mm.c:722`) clears `idle_pg_table[0]` after boot, VA `0x0` is unmapped in both boot and runtime contexts, causing an immediate hypervisor `#PF` (NULL pointer dereference). Any call to `apei_read()`/`apei_write()` for an unmapped `SYSTEM_MEMORY` GAR hits the same unchecked NULL dereference.

**Call paths:**
- Boot: `__start_xen()` (`xen/arch/x86/setup.c:1993`) -> `acpi_boot_init()` (`xen/arch/x86/acpi/boot.c:758`) -> `erst_init()` (`xen/drivers/acpi/apei/erst.c:817`) -> `erst_get_erange()` (`erst.c:369,373,377`) -> `apei_exec_run()` -> `__apei_exec_run()` -> `__apei_exec_{read,write}_register()` (`apei-base.c:77,121,127`) -> `apei_{read,write}()` (`apei-io.c:301,320`) -> `apei_{read,write}_mem()` (`apei-io.c:235,263`).
- Runtime fatal MCE panic: `mcheck_cmn_handler()` (`xen/arch/x86/cpu/mcheck/mce.c:514,523`) -> `mc_panic()` (`mce.c:1697`) or `mce_softirq()` -> `mce_delayed_action()` (`mce.c:1801`) -> `x86_mcinfo_dump()` (`mce.c:939-940`) -> `x86_mcinfo_apei_save()` (`mce.c:890`) -> `apei_write_mce()` (`xen/arch/x86/cpu/mcheck/mce-apei.c:88`) -> `erst_write()` (`erst.c:636`) -> `__erst_write_to_storage(0)` (`erst.c:461-485`) -> `apei_exec_run()` -> `__apei_exec_run()` -> `apei_{read,write}()` -> `apei_{read,write}_mem()`.

**Preconditions (with Qubes defaults):**
- `CONFIG_ACPI=y` (enabled by default in Qubes `r44/xen/.config:114`).
- `acpi_disabled == 0` (default on x86 Qubes hosts).
- Platform firmware exposes an ACPI `ERST` table containing a `SYSTEM_MEMORY` GAR in the last `bit_width - (bit_width / 8)` bytes of a 4 KiB page (or an unmapped `SYSTEM_MEMORY` GAR).
- No guest, stub domain, or driver domain controls ERST table contents.

**Decisive observation:**
On a Xen boot with a valid ACPI ERST table whose `GET_ERROR_RANGE` (or `BEGIN_WRITE`) `SYSTEM_MEMORY` GAR sits at e.g. 64-bit address ending in `0xff8`, `apei_pre_map_gar()` succeeds (maps 1 page for 8 bytes), and the first `apei_read()`/`apei_write()` faults with a hypervisor `#PF` at CR2 `0x0` inside `apei_read_mem()` or `apei_write_mem()`. Passing `width / 8` to `__apei_ioremap_fast()` and returning `-EIO` when `!addr` resolves the fault.

**Duplicate search and tree comparison:**
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`): `apei-io.c` is byte-identical (`sha256 4dcaa0381c9b4011f40a3251739646125a23fffe2cbeafc0e3ceabee61d70c68`); `git blame` shows lines `230-285` unchanged since commit `96590ca7604` (2010-08-22).
- `r43` tree (`/srv/lanes/xenwave/trees/r43/xen/drivers/acpi/apei/apei-io.c`): byte-identical to `r44`.
- `xsa-history.tsv`: no XSAs recorded for `apei-io.c`.
- Public tracker (`/srv/qubes-lab/tracker`): no prior report or finding for `apei_read_mem` or `apei_write_mem`.

**Variant check (`xenidx.py`):**
- `xenidx.py similar r44:xen/drivers/acpi/apei/apei-io.c:apei_read_mem -k 10`: returned `apei_write_mem` (0.9232, same defect, covered in this lead), `acpi_os_read_memory` (`xen/drivers/acpi/osl.c:143`, 0.8531), and `acpi_os_write_memory` (`osl.c:174`, 0.7763). Both `osl.c` functions correctly pass `width >> 3` to `acpi_os_map_memory()` and check `if (!virt_addr) return AE_ERROR;` (`osl.c:146-149,176-179`).
- `xenidx.py query --tree r44 "ioremap or map lookup passes bit width instead of bytes and dereferences pointer without NULL check" -k 10`: returned `bt_ioremap`, `ioremap`, `ioremap_wc`, `__apei_ioremap_fast`, `mcfg_ioremap`, `apei_pre_map`; no other caller has this bit-width-as-bytes bug.

**Ratings:**
- `defect: medium` - deterministic hypervisor NULL pointer dereference triggered even by spec-compliant firmware ACPI ERST tables with near-page-end MMIO registers (breaking boot in `erst_init()` or aborting fatal MCE serialization in `erst_write()`), though non-security because no guest controls the ERST table.
- `trigger under Qubes defaults: low` - requires specific host motherboard firmware whose ACPI ERST table places an MMIO register within the final 7-56 bytes of a 4 KiB page; no attacker can trigger it.
- `confidence: high` - directly visible in two lines (`apei-io.c:235,263`) compared against `apei_pre_map_gar()` (`apei-io.c:205`) and verified against `l1_bootmap` / `zap_low_mappings`.

---

## LEAD X44-0370-02 | xen/drivers/acpi/apei/apei-io.c:83 | code-note: apei_range_map truncates 64-bit page count to signed int and underflows on size==0, bypassing FIX_APEI_RANGE_MAX

**Classification:** `code-note` (not security; boot-only trusted firmware ACPI ERST table parsing).

**Affected function:** `apei_range_map()` (`xen/drivers/acpi/apei/apei-io.c:78-97`, lines `80-96`), interacting with `apei_pre_map()` (`apei-io.c:120-136`).

**Defect description:**
`apei_range_map()` computes a 64-bit unsigned page count from `paddr_t paddr` (`u64`) and `unsigned long size` (`u64`), assigns it to signed 32-bit `int pg`, and then checks `apei_range_nr + pg > FIX_APEI_RANGE_MAX` (`64`):

```c
/* xen/drivers/acpi/apei/apei-io.c:78-97 */
static void __iomem *__init apei_range_map(paddr_t paddr, unsigned long size)
{
	int i, pg;
	int start_nr, cur_nr;

	pg = ((((paddr + size -1) & PAGE_MASK)
		 - (paddr & PAGE_MASK)) >> PAGE_SHIFT) + 1;
	if (apei_range_nr + pg > FIX_APEI_RANGE_MAX)
		return NULL;

	start_nr = apei_range_nr + pg -1;
	for (i = 0; i < pg; i++) {
		cur_nr = start_nr - i;
		set_fixmap_nocache(FIX_APEI_RANGE_BASE + cur_nr,
					paddr + (i << PAGE_SHIFT));
		apei_range_nr++;
	}

	return fix_to_virt(FIX_APEI_RANGE_BASE + start_nr);
}
```

`erst_init()` (`xen/drivers/acpi/apei/erst.c:829`) passes `erst_erange.base` and `erst_erange.size` directly from firmware ERST actions (`erst_get_erange()`) into `apei_pre_map()` -> `apei_range_map()` with no zero or upper-bound validation. Three memory-safety failure modes result:

1. **Page-aligned `paddr` with `size == 0`:** `(paddr + 0 - 1) & PAGE_MASK` equals `(paddr & PAGE_MASK) - PAGE_SIZE`. Unsigned 64-bit subtraction yields `0xfffffffffffff000ULL`; shifting right by 12 and adding 1 yields `0x0010000000000000ULL`, which truncates to `int pg = 0`. The `FIX_APEI_RANGE_MAX` check passes, `start_nr` becomes `apei_range_nr - 1` (`-1` on the first mapping), the loop maps zero pages, and line 96 returns non-NULL `fix_to_virt(FIX_APEI_RANGE_BASE - 1)` = `fix_to_virt(FIX_TBOOT_MAP_ADDRESS)`, aliasing an unrelated fixmap slot.
2. **Large `size` with bit 31 of the page count set** (e.g., `size = 0x80000000000UL`, 8 TiB, or `0xff000000000UL`): `pg` truncates to a negative signed 32-bit `int`, bypassing `apei_range_nr + pg > FIX_APEI_RANGE_MAX`. Zero pages are mapped, `start_nr` is negative (or overflows signed `int` for `INT_MIN`), and line 96 returns a non-NULL out-of-bounds virtual address outside the APEI fixmap window while `apei_pre_map()` stores the un-truncated `map->size` and returns that pointer as `erst_erange.vaddr`. On a later fatal MCE, `erst_write()` passes `record->record_length <= erst_erange.size` and writes via `memcpy(erst_erange.vaddr, ...)` to an unmapped or unrelated Xen virtual address.
3. **Large `size` wrapping `pg` modulo `2^32` into `1..64`** (e.g., `size = 0x100000001000UL`, 16 TiB + 4 KiB): `pg` truncates to `1`, bypassing `FIX_APEI_RANGE_MAX` and mapping only 1 fixmap page (`4 KiB`), while `apei_pre_map()` (`apei-io.c:128-129`) records `map->size = 0x100000001000UL` in `apei_iomaps`. Subsequent lookups in `[paddr + 0x1000, paddr + 0x100000001000)` falsely match this 1-page entry and compute out-of-bounds virtual addresses stepping through adjacent fixmap slots (`FIX_TBOOT_MAP_ADDRESS`, `FIX_MSIX_IO_RESERV_*`, `FIX_HPET_BASE`, `FIX_IO_APIC_BASE_*`, `FIX_APIC_BASE`) and past `FIXADDR_TOP`.

**Call path:**
`__start_xen()` (`xen/arch/x86/setup.c:1993`) -> `acpi_boot_init()` (`xen/arch/x86/acpi/boot.c:758`) -> `erst_init()` (`xen/drivers/acpi/apei/erst.c:829`) -> `apei_pre_map(erst_erange.base, erst_erange.size)` (`apei-io.c:120`) -> `apei_range_map()`.

**Preconditions (with Qubes defaults):**
- `CONFIG_ACPI=y` (default in `r44/xen/.config:114`), `acpi_disabled == 0`.
- Malformed or corrupt firmware ACPI ERST table whose `ACPI_ERST_GET_ERROR_LENGTH` action returns `size == 0` (with page-aligned `base`) or a huge `size >= 8 TiB` (or `base + size` wraparound).
- No guest, stub domain, or driver domain reaches this `__init` path.

**Decisive observation:**
Calling `apei_pre_map(0x100000, 0)` (with `apei_range_nr == 0`) returns non-NULL `fix_to_virt(FIX_TBOOT_MAP_ADDRESS)` instead of `NULL`, and calling `apei_pre_map(0x100000, 0x100000001000UL)` maps 1 page while recording `map->size == 0x100000001000UL` instead of failing with `NULL` when the requested range exceeds `FIX_APEI_RANGE_MAX` (64 pages).

**Duplicate search and tree comparison:**
- Newest upstream Xen (`HEAD` `119f9b8f47`, `4.23-dev-636-g119f9b8f47`): `apei-io.c` is byte-identical (`git blame` shows lines `78-97` from `96590ca7604`, `500483a2156`, `aca7d2a72e5`).
- `r43` tree: byte-identical to `r44`.
- `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding for `apei_range_map`.

**Variant check (`xenidx.py`):**
- `xenidx.py similar r44:xen/drivers/acpi/apei/apei-io.c:apei_range_map -k 10`: returned `__acpi_map_table` (`xen/arch/x86/acpi/lib.c:43`, 0.7977), which uses `unsigned long mapped_size` and checks `--idx < FIX_ACPI_BEGIN` per page (no 32-bit `int` page-count truncation).
- `xenidx.py query --tree r44 "page count truncated to signed int bypassing fixmap range limit" -k 10`: no other fixmap allocator with this truncation pattern.

**Ratings:**
- `defect: medium` - clear 64-to-32-bit signed truncation and zero-size underflow bypassing the 64-page fixmap bound, returning out-of-bounds fixmap/hypervisor virtual addresses or creating vastly undersized mappings; non-security because it runs only at boot on trusted firmware tables.
- `trigger under Qubes defaults: low` - requires broken/malformed platform firmware returning `size == 0` or `>= 8 TiB` from ERST `GET_ERROR_LENGTH`; no attacker path.
- `confidence: high` - verified algebraically and directly from lines `80-96` and `127-136` of `apei-io.c`.

---

## LEAD X44-0370-03 | xen/drivers/acpi/apei/apei-io.c:57 | code-note: __apei_find_iomap overflows paddr + size in 64-bit unsigned addition, returning an unrelated mapping and wild virtual pointer

**Classification:** `code-note` (not security; boot and fatal hardware MCE panic path on trusted firmware ACPI ERST tables only).

**Affected function:** `__apei_find_iomap()` (`xen/drivers/acpi/apei/apei-io.c:51-62`, lines `57-58`), via `__apei_ioremap_fast()` (`apei-io.c:64-74`).

**Defect description:**
`__apei_find_iomap()` tests whether an existing `struct apei_iomap` covers `[paddr, paddr + size)` using unchecked 64-bit unsigned addition on both sides:

```c
/* xen/drivers/acpi/apei/apei-io.c:51-62 */
static struct apei_iomap *__apei_find_iomap(paddr_t paddr,
					    unsigned long size)
{
	struct apei_iomap *map;

	list_for_each_entry(map, &apei_iomaps, list) {
		if (map->paddr + map->size >= paddr + size &&
		    map->paddr <= paddr)
			return map;
	}
	return NULL;
}
```

If `paddr + size` wraps modulo `2^64` (for example, a malformed firmware GAR at `paddr = 0xfffffffffffffffcULL` with `bit_width = 64` -> `size = 8`, giving `paddr + size = 4`, or a malformed `erst_erange` where `base + size` wraps), `map->paddr + map->size >= paddr + size && map->paddr <= paddr` falsely succeeds against any previously mapped lower-address `struct apei_iomap` on `apei_iomaps`. `__apei_ioremap_fast()` (`apei-io.c:71`) then returns `map->vaddr + (paddr - map->paddr)`, where `paddr - map->paddr` is far beyond `map->size`, yielding a wild out-of-bounds hypervisor virtual address that `apei_pre_map()` accepts without creating a mapping or `apei_read_mem()` / `apei_write_mem()` immediately dereference. Conversely, if a mapping ends at `2^64` (`map->paddr = 0xfffffffffffff000ULL`, `map->size = 0x1000`), `map->paddr + map->size` wraps to `0`, causing subsequent lookups of that mapping to fail and return `NULL`.

**Call paths:**
- Boot: `erst_init()` -> `apei_pre_map_gar()` / `apei_pre_map()` -> `__apei_ioremap_fast()` (`apei-io.c:69`) -> `__apei_find_iomap()`, and error unwind `apei_post_unmap()` (`apei-io.c:148`).
- Runtime fatal MCE panic: `mc_panic()` / `mce_delayed_action()` -> `x86_mcinfo_dump()` -> `apei_write_mce()` -> `erst_write()` -> `__erst_write_to_storage(0)` -> `apei_{read,write}_mem()` -> `__apei_ioremap_fast()` -> `__apei_find_iomap()`.

**Preconditions (with Qubes defaults):**
- `CONFIG_ACPI=y` (default in `r44/xen/.config:114`), `acpi_disabled == 0`.
- Malformed firmware ACPI ERST table with at least one prior lower-address mapping in `apei_iomaps` and a GAR or `erst_erange` whose `paddr + size` wraps `uint64_t`.
- No guest, stub domain, or driver domain controls ERST addresses or sizes.

**Decisive observation:**
With any existing entry on `apei_iomaps` (e.g., `map->paddr = 0xfe000000`, `map->size = 0x1000`), calling `apei_pre_map(0xfffffffffffffffcULL, 8)` causes `__apei_find_iomap()` to return that unrelated entry and `__apei_ioremap_fast()` to return `map->vaddr + 0xffffffff01fffffcULL` instead of `NULL`.

**Duplicate search and tree comparison:**
- Newest upstream Xen (`HEAD` `119f9b8f47`, `4.23-dev-636-g119f9b8f47`): byte-identical (`git blame` commit `96590ca7604`).
- `r43` tree: byte-identical to `r44`.
- `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding for `__apei_find_iomap`.

**Variant check (`xenidx.py`):**
- `xenidx.py similar r44:xen/drivers/acpi/apei/apei-io.c:__apei_find_iomap -k 10` and `xenidx.py query --tree r44 "address plus size unsigned overflow in range containment lookup" -k 10`: reviewed hits (`__apei_ioremap_fast`, `apei_pre_map`, `apei_post_unmap`, `check_load_address`, `elf_access_ok`, `vlapic_range`); no other copy of this APEI list lookup exists in chunk `X44-0370`.

**Ratings:**
- `defect: low` - genuine integer-overflow range-check bypass returning an out-of-bounds virtual pointer, but reachable only with corrupt top-of-64-bit-address-space firmware addresses.
- `trigger under Qubes defaults: low` - requires corrupt firmware ERST addresses wrapping 64-bit physical space; no attacker path.
- `confidence: high` - exact arithmetic overflow directly evident at `apei-io.c:57-58` and `71`.

---

## LEAD X44-0370-04 | xen/drivers/acpi/apei/apei-base.c:57 | code-note: apei_exec_ctx_init leaves value, var1, var2, src_base, and dst_base uninitialized on callers' stack

**Classification:** `code-note` (not security; boot and fatal hardware MCE panic path on trusted firmware ACPI ERST tables only).

**Affected function:** `apei_exec_ctx_init()` (`xen/drivers/acpi/apei/apei-base.c:57-71`).

**Defect description:**
`apei_exec_ctx_init()` sets only the table descriptor fields of `struct apei_exec_context` and leaves its five 64-bit interpreter register/address fields (`value`, `var1`, `var2`, `src_base`, `dst_base`) uninitialized:

```c
/* xen/drivers/acpi/apei/apei-base.c:57-71 */
int apei_exec_ctx_init(struct apei_exec_context *ctx,
			struct apei_exec_ins_type *ins_table,
			u32 instructions,
			struct acpi_whea_header *action_table,
			u32 entries)
{
	if (!ctx)
		return -EINVAL;

	ctx->ins_table = ins_table;
	ctx->instructions = instructions;
	ctx->action_table = action_table;
	ctx->entries = entries;
	return 0;
}
```

Every caller in `xen/drivers/acpi/apei/erst.c` (`erst_get_erange()` at `:365`, `__erst_write_to_storage()` at `:455`, `erst_init()` at `:787`, plus `#ifndef NDEBUG` callers) allocates `struct apei_exec_context ctx;` uninitialized on the hypervisor stack and initializes it solely through `erst_exec_ctx_init(&ctx)` -> `apei_exec_ctx_init()`. While `__apei_exec_run()` initializes `ctx->ip = 0` (`apei-base.c:167`), none of `value`, `var1`, `var2`, `src_base`, or `dst_base` are zeroed. If a firmware ERST action executes an instruction that reads any of those fields before writing them (for example, `ACPI_ERST_GET_ERROR_RANGE` containing only `ACPI_ERST_NOOP` followed by `range->base = apei_exec_ctx_get_output(&ctx)` at `erst.c:372`, or `ACPI_ERST_BEGIN_WRITE` executing `WRITE_REGISTER`, `GOTO`, `ADD`, or `MOVE_DATA` before loading the corresponding register/base/length), Xen reads uninitialized hypervisor stack memory - and in the `GET_ERROR_RANGE` / `MOVE_DATA` cases passes uninitialized stack values as physical addresses/sizes to `apei_pre_map()` or `ioremap()`/`memmove()`.

**Call paths:**
- Boot: `__start_xen()` -> `acpi_boot_init()` -> `erst_init()` -> `erst_get_erange()` (`erst.c:365,368`) -> `erst_exec_ctx_init()` (`erst.c:359`) -> `apei_exec_ctx_init()`.
- Runtime fatal MCE panic: `mc_panic()` / `mce_delayed_action()` -> `x86_mcinfo_dump()` -> `apei_write_mce()` -> `erst_write()` -> `__erst_write_to_storage(0)` (`erst.c:455,460`) -> `erst_exec_ctx_init()` -> `apei_exec_ctx_init()`.

**Preconditions (with Qubes defaults):**
- `CONFIG_ACPI=y` (default in `r44/xen/.config:114`), `acpi_disabled == 0`.
- Firmware ACPI ERST table contains an action sequence that reads `value`, `var1`, `var2`, `src_base`, or `dst_base` without first writing it in the same `struct apei_exec_context` (e.g., a `NOOP`-only `GET_ERROR_RANGE`, or `MOVE_DATA`/`WRITE_REGISTER` without a preceding load).
- No guest, stub domain, or driver domain controls ERST action sequences.

**Decisive observation:**
Inspecting `struct apei_exec_context` immediately after `apei_exec_ctx_init(&ctx, ...)` on a stack-allocated `ctx` shows `value`, `var1`, `var2`, `src_base`, and `dst_base` retain prior stack contents; running a `NOOP`-only `ACPI_ERST_GET_ERROR_RANGE` action returns `0` and propagates uninitialized `ctx.value` into `erst_erange.base`. Zeroing `ctx` (`memset(ctx, 0, sizeof(*ctx))` or initializing the five fields to `0`) in `apei_exec_ctx_init()` eliminates the uninitialized stack read.

**Duplicate search and tree comparison:**
- Newest upstream Xen (`HEAD` `119f9b8f47`, `4.23-dev-636-g119f9b8f47`): `apei-base.c` is byte-identical (`sha256 1e525dab9b836e09661858629c929d359c71175aa4bd967740858917240df157`; `git blame` lines `57-71` unchanged since `96590ca7604`).
- `r43` tree: `apei_exec_ctx_init()` body is identical (lines `54-68` in `r43`, only header `#include` ordering differs).
- `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding for `apei_exec_ctx_init`.

**Variant check (`xenidx.py`):**
- `xenidx.py similar r44:xen/drivers/acpi/apei/apei-base.c:apei_exec_ctx_init -k 10`: returned `erst_exec_ctx_init` (`erst.c:357`, 0.8773, sole caller wrapper) and other `apei_exec_*` helpers in this chunk; no other context initializer in `X44-0370`.

**Ratings:**
- `defect: low` - uninitialized stack read (CWE-457) in the ERST interpreter context, but only triggered if firmware supplies an incomplete/malformed action sequence that reads an interpreter register before setting it.
- `trigger under Qubes defaults: low` - requires broken/non-standard firmware ERST action sequences; normal ACPI-compliant ERST tables write each register before reading it, and no attacker can reach it.
- `confidence: high` - directly verified across `apei_exec_ctx_init()` (`apei-base.c:57-71`), `struct apei_exec_context` (`apei-internal.h:21-32`), and all callers in `erst.c`.
