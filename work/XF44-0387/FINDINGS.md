# Findings for Chunk X44-0387 (`xen/lib/ctors.c`, `xen/lib/earlycpio.c`, `xen/lib/parse-size.c`)

All 3 functions in chunk `X44-0387` remain class `BOOT` (0 functions reachable by an HVM/PVH qube, stub domain, or driver domain under Qubes OS defaults). There are **0 security leads** under the Qubes threat model.

One **code-note** (non-security) memory-safety defect in boot-only code is recorded below per METHOD step 3.

---

## LEAD X44-0387-01 | xen/lib/earlycpio.c:132 | code-note: missing NUL-termination check on CPIO filename causes unbounded OOB read in strlcpy and printk

- **Kind:** `code-note` (not security under the Qubes threat model; boot-only parser on trusted bootloader/dom0 boot modules).
- **Path:**
  - Early microcode scan / load: `__start_xen()` (`xen/arch/x86/setup.c:1247`) -> `early_microcode_init()` (`xen/arch/x86/cpu/microcode/core.c:960`) -> `early_microcode_load()` (`core.c:801` when `opt_scan` is set, or `core.c:859` when `opt_mod_idx != 0`) -> `find_cpio_data()` (`xen/lib/earlycpio.c:67-144`, lines `124-132`).
  - Microcode cache init: `__start_xen()` (`xen/arch/x86/setup.c:2129`) -> `do_presmp_initcalls()` -> `microcode_init_cache()` (`xen/arch/x86/cpu/microcode/core.c:722`, `presmp_initcall` at `:756`) -> `find_cpio_data()` (`xen/lib/earlycpio.c:124-132`).
- **Defect:**
  In `find_cpio_data()` (`xen/lib/earlycpio.c:118-136`):
  ```c
		dptr = PTR_ALIGN(p + ch[C_NAMESIZE], 4);
		nptr = PTR_ALIGN(dptr + ch[C_FILESIZE], 4);

		if (nptr > p + len || dptr < p || nptr < dptr)
			goto quit; /* Buffer overrun */

		if ((ch[C_MODE] & 0170000) == 0100000 &&
		    ch[C_NAMESIZE] >= mypathsize &&
		    !memcmp(p, path, mypathsize)) {
			if (ch[C_NAMESIZE] - mypathsize >= MAX_CPIO_FILE_NAME) {
				printk(
				"File %s exceeding MAX_CPIO_FILE_NAME [%d]\n",
				p, MAX_CPIO_FILE_NAME);
			}
			strlcpy(cd.name, p + mypathsize, MAX_CPIO_FILE_NAME);

			cd.data = (void *)dptr;
			cd.size = ch[C_FILESIZE];
			return cd; /* Found it! */
		}
  ```
  Although lines `118-122` check that `[p, p + ch[C_NAMESIZE])` and `[dptr, dptr + ch[C_FILESIZE])` fit within `[p, p + len]`, `find_cpio_data()` never verifies that the CPIO filename in `[p, p + ch[C_NAMESIZE])` is NUL-terminated (e.g., `ch[C_NAMESIZE] > 0 && p[ch[C_NAMESIZE] - 1] == '\0'`) and does not pass a length bound to `printk` or the name copy.
  1. At line `132`, `strlcpy(cd.name, p + mypathsize, MAX_CPIO_FILE_NAME)` executes unconditionally on every match. Xen's `strlcpy()` (`xen/lib/strlcpy.c:18-28`) calls `strlen(src)` first to compute its return value, ignoring `MAX_CPIO_FILE_NAME`, `ch[C_NAMESIZE]`, and `len`.
  2. At lines `128-130`, when `ch[C_NAMESIZE] - mypathsize >= MAX_CPIO_FILE_NAME` (`18`), `printk("File %s exceeding MAX_CPIO_FILE_NAME [%d]\n", p, MAX_CPIO_FILE_NAME)` formats `p` with `%s` and no precision bound; Xen's `string()` helper (`xen/common/vsprintf.c:142`) calls unbounded `strlen(s)` when `precision < 0`.

  When a matching CPIO regular-file entry (`(ch[C_MODE] & 0170000) == 0100000`, `ch[C_NAMESIZE] >= mypathsize`, prefix matching `path`) lacks a NUL byte inside `[p + mypathsize, p + ch[C_NAMESIZE])`, both calls read past `p + ch[C_NAMESIZE]` into alignment padding or file payload bytes (copying up to 17 non-filename bytes into `cd.name`). If no NUL byte appears before `p + len` (for example, `ch[C_NAMESIZE] == 38`, `ch[C_FILESIZE] == 0`, total module size `148` bytes with `p[37] != '\0'`, where `dptr == nptr == p + len`), `strlen()` reads out of bounds past the end of the mapped boot module (`data + orig_len`) into adjacent memory until it encounters a zero byte or hits an unmapped page boundary past the 2 MiB superpage mapping in `bootstrap_map_bm()` (`xen/arch/x86/setup.c:493-525`), causing an early-boot page fault.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_MICROCODE_LOADING=y` (default `y` in `xen/arch/x86/Kconfig:333-335`; built in Qubes `r44`, confirmed by `lib/earlycpio.o` and `find_cpio_data` in `meta/r44/build/`).
  - `ucode=scan` (enables `opt_scan`; `CONFIG_MICROCODE_SCAN_DEFAULT` is not set in Qubes `xen/.config`, so `opt_scan` defaults to `false` unless `ucode=scan` is on the Xen command line) or `ucode=<idx>` / EFI `microcode_set_module()` (`opt_mod_idx != 0`).
  - A malformed or corrupted boot module / initramfs provided by the host bootloader containing a valid 110-byte CPIO `newc`/`crc` header whose pathname begins with `ucode_ops.cpio_path` (`"kernel/x86/microcode/GenuineIntel.bin"` or `"kernel/x86/microcode/AuthenticAMD.bin"`, 37 bytes) without a NUL terminator in `[p + 37, p + ch[C_NAMESIZE])`.
  - `find_cpio_data()` is in `earlycpio.init.o` (`.init.text`, discarded before dom0 or any guest runs) and operates only on trusted host boot modules.
- **Duplicate search:**
  - Newest upstream tree (`aws:/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): byte-identical (`sha256 faa69fd85ff4e56e51f5ae040ba630a0deb110f0aba45ce84ea8b2adf1265c41`). `git log -L 124,137:xen/lib/earlycpio.c` shows `printk("%s", p)` has been present since `155587481e` (2013), `strlcpy` since `39c6664a0e` (2015, sync to Linux `598bae70c2a8`), `9cbf61445c` (2023) dropped `nextoff`, and `f6cd299be9` (Jan 2026) moved `xen/common/earlycpio.c` to `xen/lib/earlycpio.c`.
  - `r43` comparison: `xen/common/earlycpio.c:129-137` has the exact same defect (differing only by the removed `nextoff` parameter).
  - `xsa-history.tsv`: no XSAs recorded for `xen/lib/earlycpio.c` or `xen/common/earlycpio.c`.
  - Tracker (`aws:/srv/qubes-lab/tracker`): no existing finding or advisory for `find_cpio_data` / `earlycpio.c` (only build logs and mailing-list index lines for `earlycpio: lib-ify earlycpio.c`).
  - Variant check (`xenidx.py similar r44:xen/lib/earlycpio.c:find_cpio_data` and `query`): the closest boot archive header parser (`xen/common/unlzo.c:parse_header`, lines `67-122`) checks `end - parse < l + 4` and skips the filename bytes without calling `strlen`, `strlcpy`, or `printk("%s")`.
- **Ratings:**
  - `defect: medium` — clear out-of-bounds read past `p + ch[C_NAMESIZE]` and past the mapped boot module (`p + len`) via unbounded `strlen()` in `strlcpy()` and `printk("%s")`, which can read adjacent memory or trigger a `#PF` crash during early boot on a non-NUL-terminated CPIO filename.
  - `trigger under Qubes defaults: low` — boot-only code reading trusted bootloader/dom0 boot modules before any domain starts; standard CPIO generators (`cpio -H newc`, `dracut`) always include the terminating NUL byte in `c_namesize`, and no untrusted guest, stub domain, or driver domain can supply or modify boot modules.

---

## Checked Non-Lead Notes

- `xen/lib/ctors.c:init_constructors` (`7-15`): boot-only `__init` loop over linker-defined `__ctors_start..__ctors_end` with `BUILD_BUG_ON(sizeof(size_t) != sizeof(ssize_t))`; no memory-safety defect.
- `xen/lib/earlycpio.c:127`: `ch[C_NAMESIZE] - mypathsize >= MAX_CPIO_FILE_NAME` is off by one for the warning threshold on a NUL-terminated suffix of 17 bytes (`ch[C_NAMESIZE] - mypathsize == 18`, which fits in `char name[18]` with its NUL byte); warning-only quirk, not a memory-safety defect.
- `xen/lib/parse-size.c:parse_size_and_unit` (`3-40`): `ret <<= 10` (up to 40 bits) on `unsigned long long` silently wraps modulo `2^64` on oversized Xen boot command-line inputs (as does `simple_strtoull()`), without UB or memory-safety impact; `*s1`, `s1++`, and `ps` are properly bounded and NULL-checked.
