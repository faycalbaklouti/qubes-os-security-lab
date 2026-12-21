# Findings - X44-0321

No guest-reachable security vulnerabilities were found in chunk `X44-0321` (`xen/arch/x86/bzimage.c:1-149`, tree `r44`). All 4 functions remain in class `BOOT` (`0` class changes): every function and `orig_image_len` is placed in `bzimage.init.o`, invoked solely from `__start_xen()` on the bootloader-supplied dom0 kernel module `bi->mods[0]`, and zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:853-869`) before any untrusted guest exists.

Four clear boot-only memory-safety defects in `xen/arch/x86/bzimage.c` (reachable only via the trusted bootloader / dom0 kernel image at host boot, outside the untrusted-guest threat model) are recorded below as `code-note` leads.

---

## LEAD X44-0321-01 | xen/arch/x86/bzimage.c:13 | code-note: out-of-bounds read before buffer in output_length when image_len < 4

**Classification:** `code-note` (not security under the Qubes OS threat model; `BOOT`-only dom0 kernel loading path).

**Defect description:**
`output_length()` dereferences `*(uint32_t *)(image + image_len - 4)` unconditionally without checking that `image != NULL` or `image_len >= 4`:

```c
/* xen/arch/x86/bzimage.c:11-14 */
static __init unsigned long output_length(void *image, unsigned long image_len)
{
    return *(uint32_t *)(image + image_len - 4);
}
```

Neither caller checks `image_len >= 4` before invoking `output_length()`:
- In `bzimage_headroom()` (`bzimage.c:80-94`): if the bootloader provides a 0-byte dom0 kernel module (`bi->mods[0].size == 0`), `bootstrap_map_bm(&bi->mods[0])` (`setup.c:508-509,525,1521`) returns `NULL`. Both `bzimage_check(NULL, 0)` (line 57, `0 < 0x250`) and `elf_is_elfbinary(NULL, 0)` (`libelf-tools.c:361`, `0 < 52`) return `0`, so line 94 calls `output_length(NULL, 0)` and dereferences `(uint32_t *)0xfffffffffffffffc` (`NULL - 4`).
- If `bi->mods[0].size` is 1, 2, or 3 bytes, `bzimage_check()` and `elf_is_elfbinary()` both return `0`, and `output_length(image_start, 1..3)` reads 1-3 bytes before `image_start` (crossing behind the page-aligned start of the module, enforced by `setup.c:1502`).
- If a bzImage header (`bzimage_check() == 1`) specifies `hdr->payload_length < 4`, `bzimage_headroom()` sets `image_length = hdr->payload_length` (line 87) and `orig_image_len = image_length` (line 93), `elf_is_elfbinary()` returns `0`, and both `bzimage_headroom()` (line 94) and `bzimage_parse()` (line 127) call `output_length()` with length `< 4`, reading 1-4 bytes before the payload pointer.

**Path:**
1. `__start_xen()` (`xen/arch/x86/setup.c:1521`) -> `bzimage_headroom(bootstrap_map_bm(&bi->mods[0]), bi->mods[0].size)` (`xen/arch/x86/bzimage.c:73`) -> `output_length(image_start, image_length)` (`bzimage.c:94` -> `bzimage.c:13`).
2. `__start_xen()` (`setup.c:2212`) -> `create_dom0()` (`setup.c:1122`) -> `construct_dom0()` (`dom0_build.c:643,645`) -> `dom0_construct_pv()`/`dom0_construct_pvh()` -> `dom0_construct()` (`pv/dom0_build.c:429`) or `pvh_load_kernel()` (`hvm/dom0_build.c:667`) -> `bzimage_parse()` (`bzimage.c:106`) -> `output_length(*image_start, orig_image_len)` (`bzimage.c:127` -> `bzimage.c:13`).

**Preconditions (Qubes defaults):**
- Requires the trusted host bootloader (GRUB/EFI) to supply a dom0 kernel boot module (`bi->mods[0]`) with size `0..3` bytes, or a bzImage (`HdrS`, version `>= 2.08`) whose `payload_length < 4`.
- Optional features: none required; `bzimage.init.o` is built unconditionally (`xen/arch/x86/Makefile:18`), `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_XSM` disabled, `CONFIG_XEN_GUEST`/`CONFIG_PV_SHIM` disabled.

**Duplicate search & variants:**
- Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` `119f9b8f47`): `xen/arch/x86/bzimage.c` is byte-identical to `r44`; defect is still present.
- Tree `r43` (`xen/arch/x86/bzimage.c:12-15`): identical defect.
- `xsa-history.tsv`: `XSA-55` (`943de71cf07d`) added length bounds checking to `elf_is_elfbinary()` in `bzimage.c` (2013) to prevent OOB reads on short images, but left `output_length()` unchecked.
- Tracker (`/srv/qubes-lab/tracker`): no prior finding or advisory covers `bzimage.c`.
- Variant check (`xenidx.py similar` / `grep`): `xen/common/device-tree/kernel.c:19-26,52,65` (ARM/RISC-V, not built on x86 Qubes) has a parallel `output_length()` called after checking `size < 2` (still underflowing for `size == 2` or `3`), though it uses `memcpy` instead of direct `uint32_t *` dereference.

**Ratings:**
- `defect: medium` — deterministic 1-4 byte out-of-bounds read before the buffer (or `(void *)-4` dereference crashing early boot on a 0-byte module), though restricted to trusted boot input.
- `trigger under Qubes defaults: low` — requires a corrupt, truncated, or empty dom0 kernel image loaded by the host bootloader; standard Qubes dom0 kernels are multi-megabyte Linux bzImages.

---

## LEAD X44-0321-02 | xen/arch/x86/bzimage.c:86 | code-note: unchecked setup_sects, 32-bit payload_offset wraparound, and unchecked payload_length in bzimage_headroom and bzimage_parse

**Classification:** `code-note` (not security under the Qubes OS threat model; `BOOT`-only dom0 kernel loading path).

**Defect description:**
When `bzimage_check()` returns `1` (`len >= 0x250`, `"HdrS"` magic, version `>= 2.08`), both `bzimage_headroom()` (lines 84-88) and `bzimage_parse()` (lines 116-120) advance the image pointer and replace the image length directly from `struct setup_header` fields without validating that the payload lies within the boot module:

```c
/* xen/arch/x86/bzimage.c:84-95 (duplicated in bzimage_parse at lines 116-120) */
    if ( err > 0 )
    {
        image_start += (hdr->setup_sects + 1) * 512 + hdr->payload_offset;
        image_length = hdr->payload_length;
    }

    if ( elf_is_elfbinary(image_start, image_length) )
        return 0;

    orig_image_len = image_length;
    headroom = output_length(image_start, image_length);
    if (gzip_check(image_start, image_length))
```

Three bounds errors occur in these lines:
1. **Missing upper-bound check on payload start and length:** Neither `bzimage_check()`, `bzimage_headroom()`, nor `bzimage_parse()` verifies that `offset = (hdr->setup_sects + 1) * 512 + hdr->payload_offset` is within the original `image_length` or that `offset + hdr->payload_length <= image_length` (without overflow). `hdr->payload_offset` and `hdr->payload_length` are arbitrary `uint32_t` values (up to ~4 GiB each), so `image_start` can point far outside the `bootstrap_map_bm()` mapping (`setup.c:511-520`) and `image_length` (saved into `orig_image_len` at line 93) can exceed the remaining mapped memory. Subsequent reads in `elf_is_elfbinary()` (lines 90, 122), `output_length()` (lines 94, 127), `gzip_check()` (line 95), `perform_gunzip()` (line 129), `decompress()` (line 130), and—if `elf_is_elfbinary()` succeeds at line 122—`elf_init()` (`pv/dom0_build.c:432`, `hvm/dom0_build.c:673`) then access out-of-bounds memory.
2. **32-bit unsigned integer wraparound in offset calculation:** `hdr->setup_sects` is `uint8_t` (promoted to `int`), `(hdr->setup_sects + 1) * 512` has type `int` (up to `131072 = 0x20000`), and `hdr->payload_offset` has type `uint32_t`. Under C99 usual arithmetic conversions, `int + uint32_t` is evaluated in 32-bit `unsigned int`, wrapping modulo `2^32` whenever `hdr->payload_offset >= 0x100000000 - (hdr->setup_sects + 1) * 512` (e.g., `setup_sects == 0`, `payload_offset == 0xfffffe00` wraps to `0`). If wraparound yields offset `0` together with `payload_length == 0` and a zeroed 4-byte underflow read in `output_length()`, `headroom` becomes `0` and `bzimage_parse()` hits `BUG_ON(!(image_base < *image_start))` at line 125.
3. **Unchecked `bootstrap_map_bm()` NULL return (related):** At `setup.c:1521`, if `bi->mods[0].size` exceeds the bootstrap map window (`BOOTSTRAP_MAP_LIMIT - BOOTSTRAP_MAP_BASE`, ~1008 MiB, `setup.c:514-515`), `bootstrap_map_bm()` returns `NULL` and `bzimage_headroom(NULL, size)` passes `NULL` with `size >= 0x250` to `bzimage_check()`, dereferencing `NULL + 0x202`.

**Path:**
1. `__start_xen()` (`xen/arch/x86/setup.c:1521`) -> `bzimage_headroom()` (`xen/arch/x86/bzimage.c:84-95`).
2. `__start_xen()` (`setup.c:2212`) -> `create_dom0()` -> `construct_dom0()` -> `dom0_construct()` (`pv/dom0_build.c:429`) or `pvh_load_kernel()` (`hvm/dom0_build.c:667`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:116-130`).

**Preconditions (Qubes defaults):**
- Requires a malformed or corrupted dom0 bzImage kernel (`HdrS`, version `>= 2.08`) supplied by the trusted host bootloader with out-of-range `setup_sects`, `payload_offset`, or `payload_length`.
- Optional features: none required; `bzimage.init.o` is built unconditionally (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_XSM` off, `CONFIG_XEN_GUEST`/`CONFIG_PV_SHIM` off).

**Duplicate search & variants:**
- Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` `119f9b8f47`): `xen/arch/x86/bzimage.c` is byte-identical to `r44`; defect is still present.
- Tree `r43` (`xen/arch/x86/bzimage.c:85-89,117-121`): identical defect.
- `xsa-history.tsv`: `XSA-55` (`943de71cf07d`) added the length argument to `elf_is_elfbinary()` at lines 90 and 122, but did not validate `hdr->setup_sects`, `hdr->payload_offset`, or `hdr->payload_length`, allowing unchecked header fields to defeat that length check.
- Upstream mailing list / tracker check: `/srv/qubes-lab/tracker/work/EXP-U67-ver/logs/xen-devel-idx/2026-10.html` lists an upstream `xen-devel` patch series `[PATCH v2] x86/bzimage: Check that the payload lies within the image` (Stefano Stabellini, Oct 2026, discussed with Roger Pau Monne and Jan Beulich), which has not landed in `r44`, `r43`, or `QubesOS/xen` `dev-qubes` (`119f9b8f47`). No tracker advisory or finding covers `bzimage.c`.
- Variant check (`xenidx.py similar` / `query`): `tools/libs/guest/xg_dom_bzimageloader.c` is a separate userspace loader excluded from the wave; within `xen/`, no other x86 parser reads `struct setup_header`.

**Ratings:**
- `defect: medium` — missing bounds validation and 32-bit offset wraparound permit arbitrary out-of-bounds reads (up to ~4-8 GiB past module start) and boot crash during dom0 loading, though boot-only on trusted input.
- `trigger under Qubes defaults: low` — requires a corrupted or malformed dom0 bzImage header supplied by the trusted bootloader.

---

## LEAD X44-0321-03 | xen/arch/x86/bzimage.c:110 | code-note: bzimage_parse passes headroom-inflated image_len to bzimage_check and elf_is_elfbinary

**Classification:** `code-note` (not security under the Qubes OS threat model; `BOOT`-only dom0 kernel loading path).

**Defect description:**
After `bzimage_headroom()` computes `bm->arch.headroom`, `__start_xen()` relocates the dom0 kernel module and adds `headroom` into `bm->size`:

```c
/* xen/arch/x86/setup.c:1614-1620 */
            if ( s < end && (bm->arch.headroom || (end - size) > bm->start) )
            {
                move_memory(end - size + bm->arch.headroom, bm->start, bm->size);
                bm->start = (end - size);
                bm->size += bm->arch.headroom;
                bm->arch.relocated = true;
            }
```

Both callers of `bzimage_parse()` (`xen/arch/x86/pv/dom0_build.c:423-429` and `xen/arch/x86/hvm/dom0_build.c:652-667`) then set `image_start = image_base + image->arch.headroom` while passing `image_len = image->size` (`= orig_size + headroom`):

```c
/* xen/arch/x86/bzimage.c:106-123 */
int __init bzimage_parse(void *image_base, void **image_start,
                         unsigned long *image_len)
{
    struct setup_header *hdr = (struct setup_header *)(*image_start);
    int err = bzimage_check(hdr, *image_len);
    unsigned long output_len;
...
    if ( elf_is_elfbinary(*image_start, *image_len) )
        return 0;
```

Only `*image_len - (*image_start - image_base)` (`= orig_size`) bytes actually belong to the module starting at `*image_start`, yet `bzimage_parse()` passes the full headroom-inflated `*image_len` (`= orig_size + headroom`) directly to `bzimage_check()` (line 110) and, when `err == 0`, to `elf_is_elfbinary()` (line 122):
- For any non-bzImage compressed (or truncated) dom0 kernel module with `orig_size < sizeof(struct setup_header)` (`592` bytes), `bzimage_headroom()` sees `len < 592` (`bzimage_check() == 0`) and allocates `headroom >= 4096`. When `bzimage_parse()` runs, `*image_len >= 4096 >= 592`, bypassing `bzimage_check()`'s length guard and reading `hdr->header` at `*image_start + 0x202` (up to 514+ bytes past the end of the module, into uncopied tail bytes of the relocated physical page). If those stale bytes match `"HdrS"`, `bzimage_parse()` misclassifies the module as a bzImage and reads `version`, `setup_sects`, `payload_offset`, and `payload_length` from uncopied memory.
- Similarly, for `orig_size < sizeof(Elf32_Ehdr)` (`52` bytes), passing the inflated `*image_len` bypasses XSA-55's `image_size < sizeof(*ehdr)` guard in `elf_is_elfbinary()`.
- In addition, any payload bounds check added inside `bzimage_check(hdr, len)` (as in `X44-0321-02`) will allow payloads extending up to `headroom` bytes past the true end of the relocated module during `bzimage_parse()` unless `*image_len` is first reduced by `*image_start - image_base`.

**Path:**
1. `__start_xen()` (`setup.c:1521,1616-1618`) relocates `bi->mods[0]` and increments `bm->size += bm->arch.headroom`.
2. `__start_xen()` (`setup.c:2212`) -> `create_dom0()` (`setup.c:1122`) -> `construct_dom0()` (`dom0_build.c:643,645`) -> `dom0_construct()` (`pv/dom0_build.c:423-429`) or `pvh_load_kernel()` (`hvm/dom0_build.c:652-667`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:110,122`).

**Preconditions (Qubes defaults):**
- Requires a non-bzImage dom0 kernel module shorter than 592 bytes (for the immediate OOB read in `bzimage_check()`) or any relocated compressed dom0 kernel with `headroom > 0` (for the overstated `*image_len` passed to `bzimage_check()`/`elf_is_elfbinary()`).
- Optional features: none required (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_XSM` off, `CONFIG_XEN_GUEST`/`CONFIG_PV_SHIM` off).

**Duplicate search & variants:**
- Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` `119f9b8f47`): identical to `r44`; defect is still present.
- Tree `r43` (`xen/arch/x86/bzimage.c:111,123`, `pv/dom0_build.c:414-419`, `hvm/dom0_build.c:654-664`): identical defect.
- `xsa-history.tsv`: `XSA-55` (`943de71cf07d`) passed `*image_len` to `elf_is_elfbinary()` at line 122 without accounting for `bm->size += bm->arch.headroom` in `setup.c`.
- Tracker (`/srv/qubes-lab/tracker`): no prior finding covers this defect.
- Variant check: both PV (`pv/dom0_build.c:424-429`) and PVH (`hvm/dom0_build.c:652-667`) dom0 builders pass the same headroom-inflated `image->size`.

**Ratings:**
- `defect: low` — out-of-bounds read past short non-bzImage modules into uncopied tail bytes within the relocated page (and overstated length argument to `bzimage_check()`/`elf_is_elfbinary()`), boot-only on trusted input.
- `trigger under Qubes defaults: low` — real Qubes dom0 kernels are multi-megabyte Linux bzImages (`>> 592` bytes).

---

## LEAD X44-0321-04 | xen/arch/x86/bzimage.c:129 | code-note: unbounded decompression write past relocated module buffer in bzimage_parse

**Classification:** `code-note` (not security under the Qubes OS threat model; `BOOT`-only dom0 kernel loading path).

**Defect description:**
`bzimage_headroom()` sizes the relocation headroom solely from `output_length()` (the final 4 bytes of the compressed image interpreted as a little-endian `uint32_t`), and `bzimage_parse()` then decompresses in-place from `*image_start` (`image_base + headroom` + any bzImage payload offset) into `image_base` without passing or enforcing any output buffer size bound:

```c
/* xen/arch/x86/bzimage.c:93-103 */
    orig_image_len = image_length;
    headroom = output_length(image_start, image_length);
    if (gzip_check(image_start, image_length))
    {
        headroom += headroom >> 12; /* Add 8 bytes for every 32K input block */
        headroom += (32768 + 18); /* Add 32K + 18 bytes of extra headroom */
    } else
        headroom += image_length;
    headroom = (headroom + 4095) & ~4095;

/* xen/arch/x86/bzimage.c:127-136 */
    output_len = output_length(*image_start, orig_image_len);

    if ( (err = perform_gunzip(image_base, *image_start, orig_image_len)) > 0 )
        err = decompress(*image_start, orig_image_len, image_base);

    if ( !err )
    {
        *image_start = image_base;
        *image_len = output_len;
    }
```

None of the decompressor entry points accept or enforce the allocated output buffer size (`PAGE_ALIGN(headroom + orig_size)` at `setup.c:1602,1616-1618`):
- `perform_gunzip(char *output, char *image, unsigned long image_len)` (`xen/common/gzip/gunzip.c:7,109-141`) hardcodes `WSIZE = 0x80000000U` (2 GiB) and writes into `s->window` (`image_base`) with no check against `headroom`.
- `decompress(void *inbuf, unsigned int len, void *outbuf)` (`xen/common/decompress.c:11-38`) takes no `outbuf` length parameter and invokes `bunzip2`, `unxz`, `unlzma`, `unlzo`, `unlz4`, and `unzstd` with `flush == NULL`. When `flush == NULL`, `unxz.c:186` sets `b.out_size = (size_t)-1`, `unzstd.c:166` sets `out_len = ULONG_MAX - (unsigned long)out_buf`, and `bunzip2.c`/`unlzma.c`/`unlzo.c` write directly into `outbuf` without an upper bound.

Two concrete triggers cause out-of-bounds writes:
1. **Standalone non-gzip compressed ELF dom0 kernels:** Commit `3a2aa7c248` ("x86: allow Dom0 image to be compressed ELF") explicitly enables loading standalone compressed ELF images (not wrapped in a Linux bzImage that appends a 4-byte uncompressed size via `size_append`). Unlike `.gz` (RFC 1952 `ISIZE`), standard `.bz2`, `.xz`, `.lzma`, `.lzo`, and `.zst` files do **not** store their uncompressed length in the last 4 bytes. `output_length()` therefore reads arbitrary footer/checksum/stream bytes as `headroom` and `output_len`. Whenever those 4 bytes decode to a small value, `headroom` is only `~orig_image_len` (~1x compressed size, far smaller than a 3x-5x uncompressed kernel ELF), so `decompress()` overwrites `*image_start` (the compressed input) and overflows past `image_base + PAGE_ALIGN(headroom + orig_size)` into adjacent physical memory. (Conversely, for `.xz` whose trailing bytes end in `"YZ"` = `0x59 0x5a`, `output_length()` reads `>= ~1.5 GiB` and fails module relocation with a boot panic.)
2. **Corrupted or undersized 4-byte size trailer in any gzip or bzImage kernel:** If the trailing 4 bytes understate the true uncompressed size (corruption or >= 4 GiB mod `2^32`), `perform_gunzip()` or `decompress()` writes past the relocated module buffer into adjacent physical RAM (which may contain other boot modules, Xen itself, or end of an E820 RAM region).

**Path:**
1. `__start_xen()` (`setup.c:1521`) -> `bzimage_headroom()` (`bzimage.c:94-103`) computes `headroom` from trailing 4 bytes; `setup.c:1602,1616-1618` allocates `PAGE_ALIGN(headroom + bm->size)` bytes for the relocated module.
2. `__start_xen()` (`setup.c:2212`) -> `create_dom0()` -> `construct_dom0()` -> `dom0_construct()` (`pv/dom0_build.c:429`) or `pvh_load_kernel()` (`hvm/dom0_build.c:667`) -> `bzimage_parse()` (`bzimage.c:127-136`) -> `perform_gunzip()` (`gunzip.c:109`) or `decompress()` (`decompress.c:11`).

**Preconditions (Qubes defaults):**
- Requires either a standalone non-gzip compressed ELF dom0 kernel (e.g., `vmlinux.zst`/`.bz2`/`.xz`/`.lzo`/`.lzma`) or a corrupted/mismatched 4-byte uncompressed-length trailer in a dom0 bzImage/gzip kernel supplied by the trusted host bootloader.
- Optional features: none required (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_XSM` off, `CONFIG_XEN_GUEST`/`CONFIG_PV_SHIM` off).

**Duplicate search & variants:**
- Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` `119f9b8f47`): identical to `r44`; defect is still present.
- Tree `r43` (`xen/arch/x86/bzimage.c:94-105,128-137`): identical defect.
- `xsa-history.tsv`: `XSA-55` (`943de71cf07d`) touched only `elf_is_elfbinary()`.
- Tracker (`/srv/qubes-lab/tracker`): no prior finding covers `bzimage.c`.
- Variant check (`xenidx.py similar` / `query`): `xen/common/device-tree/kernel.c:65-76` (ARM/RISC-V, not built on x86 Qubes) also allocates based on `output_length()` and calls `perform_gunzip()` without passing `output_size` to bound output writes.

**Ratings:**
- `defect: medium` — unbounded physical memory write past the relocated boot module buffer during dom0 decompression when decompressed output exceeds `output_length()`, though boot-only on trusted bootloader input.
- `trigger under Qubes defaults: low` — Qubes OS boots a standard Linux bzImage dom0 kernel (whose Linux build appends a matching 4-byte uncompressed size trailer via `size_append`); hitting this requires a corrupted trailer or a non-standard standalone non-gzip compressed ELF dom0 kernel.

---

## Bug-class pass summary (`XEN-FINDER.template.md` items a-l)

- **(a) Sizes, counts, and indices:** Checked all arithmetic across lines 1-149 (`struct setup_header` packed layout verified: `setup_sects` at `0x1f1`, `header` at `0x202`, `version` at `0x206`, `payload_offset` at `0x248`, `payload_length` at `0x24c`, `sizeof == 0x250`). Found `X44-0321-01` (`image_len < 4` underflow in `output_length`), `X44-0321-02` (unchecked `setup_sects`/`payload_offset`/`payload_length` and 32-bit unsigned wraparound), `X44-0321-03` (headroom-inflated `*image_len`), and `X44-0321-04` (unbounded decompression output write). Verified 64-bit `headroom` arithmetic at lines 94-101 cannot overflow `unsigned long` for real modules (`output_length` is `uint32_t`, bootstrap map caps module size `< 1008 MiB`). Note: `setup_sects == 0` is not mapped to `4` per legacy Linux boot protocol (format quirk, not memory safety).
- **(b) Speculative array indexing (`array_index_nospec`):** N/A (`BOOT`-only `__init`, no guest-controlled inputs, no array indexing in `bzimage.c`).
- **(c) Guest memory / double fetch:** N/A (operates on host boot memory mapped via `bootstrap_map_bm()`, single-threaded on BSP before guests exist).
- **(d) Locking / RCU / UAF:** N/A (single-threaded BSP early boot; `orig_image_len` is non-reentrant `__initdata`, safe under `MAX_NR_BOOTDOMS == 1`).
- **(e) Reference counts:** N/A (no refcounted objects).
- **(f) Error paths:** Checked; `bzimage_parse:138` returns `0` when both `perform_gunzip()` and `decompress()` return `1` (unrecognized format), leaving `*image_start`/`*image_len` unmodified, which causes the caller's `elf_init()` to fail cleanly with "not an ELF binary" -> boot panic.
- **(g) Hypercall continuations / preemption:** N/A (no hypercall path).
- **(h) `ASSERT()` / `BUG_ON()` / `panic()`:** `bzimage_parse:125` `BUG_ON(!(image_base < *image_start))` is unreachable from guests (`BOOT`-only; reachable at boot via `X44-0321-02` 32-bit wraparound + `payload_length == 0` yielding `headroom == 0`).
- **(i) Uninitialized memory copied to guest:** N/A (no guest copy).
- **(j) 32-bit compat / PV vs HVM vs PVH:** Both PV (`pv/dom0_build.c:429`) and PVH (`hvm/dom0_build.c:667`) dom0 builders call `bzimage_parse()` identically; `CONFIG_PV32` disabled.
- **(k) XSM checks:** N/A (runs in `__start_xen()` before `xsm_set_system_active()` and before any guest exists).
- **(l) XSA history (`XSA-55`):** `943de71cf07d` added length bounds to `elf_is_elfbinary()` at lines 90 and 122, but left the surrounding `bzimage.c` length and offset checks incomplete (`X44-0321-01` through `X44-0321-04`).
