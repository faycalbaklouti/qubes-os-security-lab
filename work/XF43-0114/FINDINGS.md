# Findings - X43-0114

No attacker-reachable security vulnerabilities were found in chunk `X43-0114` (`xen/common/earlycpio.c:1-151`, 1 function, tree `r43`). `find_cpio_data()` is `__init` (`BOOT` class), runs only during early host boot on trusted multiboot modules from dom0 `/boot`, and is zeroed and unmapped by `init_done()` before any unprivileged guest exists.

One clear boot-only memory-safety defect in `find_cpio_data()` is recorded below as a `code-note`, not a security issue under the Qubes OS threat model.

---

## LEAD X43-0114-01 | xen/common/earlycpio.c:138 | code-note: find_cpio_data() reads out of bounds past CPIO filename and buffer end when a matching entry is not NUL-terminated

- **Classification:** `code-note` (clear memory-safety bug, not security: reachable only during early host boot on trusted multiboot modules from dom0 `/boot`; no untrusted guest, stub domain, or driver domain controls the input or can call this `__init` function).
- **Ratings:**
  - `defect: low` - Unbounded `strlen()` read (via `strlcpy()` at line 138 and `printk("%s")` at lines 134-136) past the declared `C_NAMESIZE` filename and past `data + len` on a malformed CPIO entry lacking NUL termination; read-only and boot-only on trusted host boot modules, though it can leak adjacent boot memory to the Xen console or fault (`#PF`) if scanning crosses an unmapped page boundary (e.g. a 2 MiB `bootstrap_map()` limit).
  - `trigger under Qubes defaults: low` - Qubes OS enables `ucode=scan` by default in `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`), so `find_cpio_data()` runs on every boot; however, standard initramfs/microcode archive builders always NUL-terminate CPIO filenames, so triggering requires a corrupted or handcrafted dom0 `/boot` module.
- **Confidence:** `high` - Direct source verification across `xen/common/earlycpio.c`, `xen/lib/strlcpy.c`, `xen/lib/strlen.c`, `xen/common/vsprintf.c`, `xen/arch/x86/cpu/microcode/core.c`, and upstream Xen git history.

### Path

1. `__start_xen()` (`xen/arch/x86/setup.c:1327`) -> `early_microcode_init()` (`xen/arch/x86/cpu/microcode/core.c:864,911`) -> `microcode_grab_module()` (`core.c:207,220`) -> `microcode_scan_module()` (`core.c:155,196`) -> `find_cpio_data(p, _blob_start, _blob_size, &offset)` (`xen/common/earlycpio.c:71`).
2. `__start_xen()` (`xen/arch/x86/setup.c:1877`) -> `microcode_init_cache()` (`core.c:807,818`) -> `microcode_scan_module()` (`core.c:196`) -> `find_cpio_data(p, _blob_start, _blob_size, &offset)`.

### Defect description

After parsing the 110-byte ASCII newc/crc CPIO header, `find_cpio_data()` checks that the aligned entry fits inside `[p, p + len)` (`xen/common/earlycpio.c:123-127`), then matches a regular file whose declared filename length is at least `mypathsize` and whose prefix equals `path` (`lines 129-143`):

```c
        dptr = PTR_ALIGN(p + ch[C_NAMESIZE], 4);
        nptr = PTR_ALIGN(dptr + ch[C_FILESIZE], 4);

        if (nptr > p + len || dptr < p || nptr < dptr)
            goto quit; /* Buffer overrun */

        if ((ch[C_MODE] & 0170000) == 0100000 &&
            ch[C_NAMESIZE] >= mypathsize &&
            !memcmp(p, path, mypathsize)) {
            *nextoff = (long)nptr - (long)data;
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

`find_cpio_data()` never verifies that the filename field `p[0 .. ch[C_NAMESIZE] - 1]` is NUL-terminated (it does not check `ch[C_NAMESIZE] > 0 && p[ch[C_NAMESIZE] - 1] == '\0'`, nor even `ch[C_NAMESIZE] > mypathsize` to leave room for a terminator). Two unbounded C-string reads follow:

1. **Unconditional OOB read at line 138 (`strlcpy`):** Xen's `strlcpy()` (`xen/lib/strlcpy.c:18-28`) calls `strlen(src)` (`xen/lib/strlen.c:11-17`) without any length limit before clamping the copy length to `size - 1`:
   ```c
   size_t strlcpy(char *dest, const char *src, size_t size)
   {
       size_t ret = strlen(src);
       ...
   ```
   When `ch[C_NAMESIZE] == mypathsize` (37 bytes for Intel/AMD microcode paths), `p + mypathsize` already points past the end of the declared filename into the alignment padding byte (`p[37]`, never checked to be NUL). More generally, for any `ch[C_NAMESIZE] >= mypathsize` with no `'\0'` byte in `p[mypathsize .. len - 1]` (for example `ch[C_NAMESIZE] == 38`, where `110 + 38 = 148` is 4-byte aligned so `dptr == p + 38` with zero padding bytes, `ch[C_FILESIZE] == 0`, and `len == 38`), `strlen(p + mypathsize)` reads past `p + ch[C_NAMESIZE]` and immediately past `data + len` into out-of-bounds memory until an arbitrary NUL byte is hit or an unmapped page faults. Even when a NUL byte exists later in the file payload, `strlcpy()` reads out of the filename field into the file data and copies non-filename bytes into `cd.name`.
2. **Conditional OOB read at lines 134-136 (`printk`):** When `ch[C_NAMESIZE] - mypathsize >= MAX_CPIO_FILE_NAME` (18), `printk("File %s exceeding MAX_CPIO_FILE_NAME [%d]\n", p, MAX_CPIO_FILE_NAME)` passes `p` to `%s` with no precision bound. In `xen/common/vsprintf.c:142`, `string()` executes `(precision < 0) ? strlen(s) : strnlen(s, precision)`, performing an unbounded `strlen(p)` scan past `p + ch[C_NAMESIZE]` and past `data + len` if no NUL byte is present, and logging out-of-bounds bytes to the console.

### Preconditions under Qubes defaults

- `CONFIG_X86=y` (enabled in Qubes `r43` `xen/.config`).
- `ucode=scan` boot parameter: **enabled by default** in Qubes OS (`GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56` and `qubes-intel-microcode/microcode_ctl.spec.in:62-69`).
- CPU vendor must be AMD or Intel and early microcode loading not disabled by hardware toggle / `rev = ~0` (`core.c:896-907`).
- A multiboot module in dom0 `/boot` (such as the initramfs) must contain a malformed uncompressed CPIO entry matching `S_IFREG` and the `kernel/x86/microcode/{AuthenticAMD,GenuineIntel}.bin` prefix without a NUL terminator in `p[mypathsize .. ch[C_NAMESIZE] - 1]` (and without NUL bytes in the remainder of the module buffer to cross `data + len`).

### Duplicate search

- **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Still present and unfixed in `xen/lib/earlycpio.c:124-137`. `git log -p --follow -- xen/lib/earlycpio.c` shows only the original import (`155587481e`), Linux resync (`39c6664a0e`, which introduced `strlcpy` on line 138 while keeping the `printk("%s")` from `155587481e`), header cleanup (`d89f48f58e`), dropping `nextoff` (`9cbf61445c`), and moving `xen/common/earlycpio.c` to `xen/lib/earlycpio.c` (`f6cd299be9`).
- **r44 tree (`xen/lib/earlycpio.c:67-144`):** Same defect present at lines 124-137.
- **`xsa-history.tsv`:** No XSAs touch `xen/common/earlycpio.c` or `xen/lib/earlycpio.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No existing advisory, proof, or finding for `find_cpio_data()` / `earlycpio.c` (only build logs, wave metadata, and an unrelated caller-side `bi->nr_modules` finding in `XF44-0339`).

### Variants checked

Checked top hits from `xenidx.py similar r43:xen/common/earlycpio.c:find_cpio_data` and `xenidx.py query --tree r43 "unterminated filename in parsed binary header passed to strlen or strlcpy or printk"`:
- `xen/common/unlzo.c:parse_header` (lines 60-115): skips filename bytes using explicit length `l` after checking `end - parse < l + 4`; does not call `strlen`/`strlcpy`/`printk("%s")`.
- `xen/common/efi/pe.c:pe_find_section` (lines 105-156): compares fixed 8-byte section names via bounded `pe_name_compare()`.
- `xen/common/libelf/libelf-tools.c:elf_strval` (lines 207-223): explicitly checks `elf_access_ok(elf, start + length, 1)` byte by byte for NUL termination up to `ELF_MAX_STRING_LENGTH` before returning a C string pointer.

---

## Other Checks in `xen/common/earlycpio.c:1-151`

- **Header parsing and loop bounds (lines 84-127):** `while (len > cpio_header_len)` guarantees at least 111 bytes remain, so both `p += 4; len -= 4` (for `!*p`) and reading 110 hex bytes (`6 + 13*8`) stay in bounds and strictly decrease `len` (no underflow or infinite loop). Magic subtraction `(ch[C_MAGIC] - 0x070701) > 1` uses unsigned arithmetic and accepts only `070701`/`070702`.
- **Pointer/size arithmetic (lines 33-34, 123-127, 144-145):** `ch[C_NAMESIZE]` and `ch[C_FILESIZE]` are 32-bit `unsigned int` and `_blob_size` (`mod[i].mod_end`) is 32-bit; on x86-64, `bootstrap_map()` maps modules below 1 GiB (`0x01000000..0x40000000`) and directmap lies in `0xffff830000000000..0xffff87ffffffffff`, so `p + ch[C_NAMESIZE]`, `dptr + ch[C_FILESIZE]`, `p + len`, and `PTR_ALIGN(..., 4)` (where `~((4) - 1)` is `(int)-4`, sign-extending to `0xfffffffffffffffcUL`) cannot wrap 64-bit addresses. `nptr > p + len || dptr < p || nptr < dptr` bounds `[dptr, dptr + ch[C_FILESIZE])` and `nptr - p <= len`.
- **`nextoff` and return struct (lines 75, 132, 140-142):** `cd` is zero-initialized on entry; `microcode_scan_module()` always passes non-NULL `&offset`; `nptr - data` fits in signed 64-bit `long`.
