# Findings for Chunk X43-0115 (`xen/common/efi/boot.c:1-1260`, tree `r43`)

All 37 functions in this chunk remain class `BOOT` (0 security leads; no guest, stub domain, or driver domain can reach them under Qubes OS defaults). The five leads below are clear boot-only memory-safety defects reported as `code-note`.

## LEAD X43-0115-01 | xen/common/efi/boot.c:329 | code-note: get_argv() omits size -= *offset on pass 2 for EFI_LOAD_OPTION, causing OOB read and potential argv heap overflow

- Classification: `code-note` (not security; early UEFI boot only, trusted firmware and boot entry).
- Entry point and call chain:
  - UEFI PE entry point `efi_start()` (`xen/arch/x86/xen.lds.S:19`, `xen/common/efi/boot.c:1263`)
  - Pass 1: `efi_start()` -> `get_argv(0, NULL, loaded_image->LoadOptions, loaded_image->LoadOptionsSize, &offset, NULL)` (`boot.c:1303`)
  - Allocation: `efi_bs->AllocatePool(EfiLoaderData, (argc + 1) * sizeof(*argv) + loaded_image->LoadOptionsSize, (void **)&argv)` (`boot.c:1306`)
  - Pass 2: `efi_start()` -> `get_argv(argc, argv, loaded_image->LoadOptions, loaded_image->LoadOptionsSize, &offset, &options)` (`boot.c:1310`)
  - Secondary consumer of `*options`: `efi_start()` -> `efi_arch_handle_cmdline(options, name.s)` (`boot.c:1474`) -> `w2s(&name)` (`xen/arch/x86/efi/efi-boot.h:324`)
- Defect in plain code terms:
  - When `loaded_image->LoadOptions` contains an `EFI_LOAD_OPTION` structure, pass 1 computes `*offset` (the byte offset past `Attributes`, `FilePathListLength`, NUL-terminated `Description`, and `FilePathList`), subtracts `*offset` from `size` at `boot.c:361` (`if ( (size -= *offset) > sizeof(*cmdline) )`), and counts tokens in `OptionalData` without requiring `OptionalData` to be NUL-terminated (unlike the plain command-line branch at `boot.c:337-339`, which checks `wmemchr`).
  - On pass 2 (`if ( argc )`, `boot.c:329-335`), `cmdline` is advanced to `data + *offset`, but `size` is never reduced by `*offset`:
    ```c
    if ( argc )
    {
        argc = 0;
        cmdline = data + *offset;
        /* EFI_LOAD_OPTION does not supply an image name as first component. */
        if ( *offset )
            argv[argc++] = NULL;
    }
    ```
  - Because `size` remains `LoadOptionsSize` instead of `LoadOptionsSize - *offset`, the loop `for ( ; size > sizeof(*cmdline) && *cmdline; size -= sizeof(*cmdline), ++cmdline )` (`boot.c:372-373`) reads up to `*offset` bytes past `data + LoadOptionsSize` whenever `OptionalData` lacks a NUL `CHAR16` (UEFI Spec 3.1.3 defines `OptionalData` as arbitrary bytes with no NUL requirement).
  - If adjacent memory past `LoadOptions` contains whitespace-separated non-zero `CHAR16` words before a `0x0000` `CHAR16`, pass 2 increments `argc` past the count returned by pass 1, causing `argv[argc++] = prev = ptr` (`boot.c:403`) to overwrite the copied argument strings starting at `argv + argc_pass1 + 1` and, when `*offset` is large relative to `OptionalData`, to write past the end of the `AllocatePool` buffer.
  - Separately, if `--` appears in unterminated `OptionalData`, pass 2 assigns `*options = cmdline` (`boot.c:398`), and `efi_arch_handle_cmdline()` passes that pointer to `w2s()` (`efi-boot.h:324`), which reads and narrows `CHAR16` values in place past `data + LoadOptionsSize` until it hits `0x0000` or a value `> 0x007f`.
- Preconditions and Qubes defaults:
  - `efi_start()` is only used when booting `xen.efi` directly from UEFI (not GRUB2 Multiboot2). Under Qubes OS 4.3 defaults, Xen is booted by GRUB2 via Multiboot2 (`efi_multiboot2()`), which does not call `get_argv()`.
  - Reaching the bug requires direct UEFI boot of `xen.efi` using an active `EFI_LOAD_OPTION` (`Boot####` entry) whose `OptionalData` is even-sized, `> 2` bytes, and not NUL-terminated.
- Duplicate search:
  - Newest upstream (`dev-qubes` at `119f9b8f47`, `xen/common/efi/boot.c:361-368`): unfixed (same code; prior commit `375f0dd538` fixed `--` `argc` return value, not the missing `size -= *offset` or missing `OptionalData` NUL check).
  - Tree `r44` (`xen/common/efi/boot.c:361-368`): unfixed (identical).
  - `xsa-history.tsv`: only `XSA-273` (`b03a57c9383b`, L1TF `l1tf_safe_maddr` in `efi_init_memory`) touched `xen/common/efi/boot.c`; no match.
  - Public tracker (`/srv/qubes-lab/tracker`): no existing mention of `get_argv`.
- Ratings:
  - `defect: medium` — clear out-of-bounds read and potential heap buffer overflow in `AllocatePool` buffer, mitigated by being boot-only on trusted firmware/boot configuration.
  - `trigger under Qubes defaults: low` — Qubes OS 4.3 defaults to GRUB2 Multiboot2 (`efi_multiboot2`), bypassing `efi_start` and `get_argv`; even under direct `xen.efi` boot it requires a non-NUL-terminated `EFI_LOAD_OPTION` `OptionalData`.

## LEAD X43-0115-02 | xen/common/efi/boot.c:465 | code-note: get_parent_handle() unsigned underflow on DevicePathNodeLength < 4 bypasses BUFFERSIZE check into huge memcpy

- Classification: `code-note` (not security; early UEFI boot only, trusted firmware).
- Entry point and call chain:
  - UEFI PE entry point `efi_start()` (`xen/common/efi/boot.c:1263`) -> `get_parent_handle(loaded_image, &file_name)` (`boot.c:1387`) -> `boot.c:465-469`
- Defect in plain code terms:
  - While walking `loaded_image->FilePath` nodes of type `MEDIA_DEVICE_PATH` / `MEDIA_FILEPATH_DP`, `get_parent_handle()` checks the node payload length against `static CHAR16 buffer[512]` (`BUFFERSIZE == 1024`):
    ```c
    if ( BUFFERSIZE < DevicePathNodeLength(dp) -
                      sizeof(*dp) + sizeof(*buffer) )
        blexit(L"Increase BUFFERSIZE");
    memcpy(buffer, fp->PathName, DevicePathNodeLength(dp) - sizeof(*dp));
    buffer[(DevicePathNodeLength(dp) - sizeof(*dp)) / sizeof(*buffer)] = 0;
    ```
  - `sizeof(*dp)` is `4` (`size_t`) and `sizeof(*buffer)` is `2` (`size_t`), so the subtraction and addition execute in unsigned 64-bit `size_t`.
  - If a malformed firmware device-path node has `DevicePathNodeLength(dp) == 2` or `3`, `(size_t)DevicePathNodeLength(dp) - 4 + 2` wraps modulo `2^64` to `0` or `1`, both `< BUFFERSIZE` (`1024`). The guard passes and `memcpy()` is called with length `SIZE_MAX - 1` or `SIZE_MAX` into the 1024-byte `.init.data` buffer, overflowing `buffer` and crashing the boot loader.
- Preconditions and Qubes defaults:
  - Requires direct UEFI boot via `efi_start()` (Qubes OS 4.3 defaults to GRUB2 Multiboot2 `efi_multiboot2`, which does not call `get_parent_handle()`).
  - Also requires firmware `LOADED_IMAGE_PROTOCOL.FilePath` to violate the UEFI specification by supplying a `MEDIA_FILEPATH_DP` node with `Length` 2 or 3 (`< sizeof(EFI_DEVICE_PATH)`).
- Duplicate search:
  - Newest upstream (`dev-qubes` at `119f9b8f47`, `xen/common/efi/boot.c:517-521`): unfixed (same code).
  - Tree `r44` (`xen/common/efi/boot.c:517-521`): unfixed (identical).
  - `xsa-history.tsv`: no match (only XSA-273 touched `boot.c`).
  - Public tracker (`/srv/qubes-lab/tracker`): no existing mention of `get_parent_handle`.
- Ratings:
  - `defect: low` — genuine unsigned underflow bypassing a bounds check into a huge `memcpy`, but only reachable on spec-violating firmware during early boot.
  - `trigger under Qubes defaults: low` — Qubes OS 4.3 uses GRUB2 Multiboot2 by default, and compliant UEFI firmware never emits a `MEDIA_FILEPATH_DP` node shorter than its 4-byte header.

## LEAD X43-0115-03 | xen/common/efi/boot.c:476 | code-note: get_parent_handle() fills private static buffer[512] without headroom for efi_start wstrcpy(tail, L".cfg") OOB write

- Classification: `code-note` (not security; early UEFI boot only, trusted firmware and ESP path).
- Entry point and call chain:
  - UEFI PE entry point `efi_start()` (`xen/common/efi/boot.c:1263`) -> `get_parent_handle(loaded_image, &file_name)` (`boot.c:1387`, returning `*leaf` into `static CHAR16 buffer[512]` at `boot.c:476` or `491`) -> `point_tail(file_name)` (`boot.c:1396`) -> `wstrcpy(tail, L".cfg")` (`boot.c:1398`, `boot.c:218-225`)
- Defect in plain code terms:
  - `get_parent_handle()` stores the image's file path component in a function-local `static CHAR16 __initdata buffer[512]` (`boot.c:418`, `BUFFERSIZE == 1024`) and accepts `DevicePathNodeLength(dp) - sizeof(*dp)` up to `BUFFERSIZE - sizeof(*buffer)` (`1022` bytes = 511 `CHAR16` elements, placing NUL at `buffer[511]`, `boot.c:465-469`). It returns `*leaf` pointing into `buffer` (`boot.c:476, 491`) without exposing the buffer capacity or reserving slack.
  - Its caller `efi_start()` (`boot.c:1396-1402`) derives candidate config filenames in place inside `buffer` by locating the last `.`, `-`, or `_` via `point_tail(file_name)` and calling `wstrcpy(tail, L".cfg")` (writing 5 `CHAR16`s = 10 bytes, including NUL):
    ```c
    while ( (tail = point_tail(file_name)) != NULL )
    {
        wstrcpy(tail, L".cfg");
        if ( read_file(dir_handle, file_name, &cfg, NULL) )
            break;
        *tail = 0;
    }
    ```
  - Because `buffer` is private to `get_parent_handle()` and only 1 trailing `CHAR16` is reserved for NUL, any valid 508-to-511-`CHAR16` UEFI file path node whose last `.`, `-`, or `_` lies at `buffer[508]`, `buffer[509]`, or `buffer[510]` causes `wstrcpy(tail, L".cfg")` to write 2 to 6 bytes (`buffer[512..514]`) past the end of `buffer[512]` in `.init.data`.
- Preconditions and Qubes defaults:
  - Requires direct UEFI boot via `efi_start()` without a builtin `.config` PE section and without `-cfg=<file>` (Qubes OS 4.3 defaults to GRUB2 Multiboot2 `efi_multiboot2`, which does not call `get_parent_handle()`).
  - Requires the UEFI `FILEPATH_DEVICE_PATH` node for `xen.efi` to be 508-511 UTF-16 code units long with a `.`, `-`, or `_` in its final 3-4 characters.
- Duplicate search:
  - Newest upstream (`dev-qubes` at `119f9b8f47`, `xen/common/efi/boot.c:451, 517-521, 529, 545, 1564`): unfixed (same `buffer[512]` check and `wstrcpy(tail, L".cfg")`).
  - Tree `r44` (`xen/common/efi/boot.c:451, 517-521, 1559`): unfixed (identical).
  - `xsa-history.tsv`: no match (only XSA-273 touched `boot.c`).
  - Public tracker (`/srv/qubes-lab/tracker`): no existing mention of `get_parent_handle` or `point_tail`.
- Ratings:
  - `defect: low` — clear 2-6 byte `.init.data` out-of-bounds write on valid spec-compliant long paths, but boot-only and limited to trusted ESP image paths.
  - `trigger under Qubes defaults: low` — Qubes OS 4.3 defaults to GRUB2 Multiboot2, and normal ESP paths like `\EFI\qubes\xen.efi` are far shorter than 508 UTF-16 code units.

## LEAD X43-0115-04 | xen/common/efi/boot.c:565 | code-note: get_value() reads out of bounds past cfg buffer when config file lacks a trailing newline (fixed upstream in df75f77092c1)

- Classification: `code-note` (not security; early UEFI boot only, trusted config file; already fixed upstream and in `r44`, still present in `r43`).
- Entry point and call chain:
  - UEFI PE entry point `efi_start()` (`xen/common/efi/boot.c:1263`) -> `read_file(..., &cfg, NULL)` (`boot.c:1399, 1409, 1431`) or `read_section(loaded_image, L"config", &cfg, NULL)` (`boot.c:1390`) -> `pre_parse(&cfg)` (`boot.c:1411, 1438`) -> `get_value(&cfg, ...)` (`boot.c:1416, 1420, 1423, 1455, 1465, 1473, 1476, 1482, 1490, 1492` and `efi_arch_cfg_file_late()` at `efi-boot.h:303, 305`).
- Defect in plain code terms:
  - In `r43`, `read_file()` (`boot.c:778, 788`) allocates `PFN_UP(size)` pages and reads `size` bytes without allocating or writing a trailing NUL byte, and `read_section()` (`boot.c:814-820`) points `cfg.ptr` directly into the PE `.config` section without a trailing NUL.
  - `pre_parse()` (`boot.c:850-852`) checks `if ( file->size && end[-1] )` and prints `"No newline at end of config file, last line will be ignored.\r\n"`, yet does not zero out the last line or append a NUL byte.
  - `get_value()` (`boot.c:534-568`) checks only `ptr < end` in the loop header, then performs unbounded string operations on the unterminated final line:
    - `ptr[slen] == ']'` (`boot.c:552`) and `ptr[ilen] == '='` (`boot.c:555`) can read `end[0]` out of bounds;
    - `while ( *ptr && isspace(*ptr) ) ptr++;` (`boot.c:559`) reads past `end` if the line ends with `item=` or trailing spaces;
    - `ptr += strlen(ptr);` (`boot.c:565`) reads out of bounds past `file->str + file->size` (and into an adjacent unmapped page if `file->size` is a multiple of `PAGE_SIZE`);
    - if the last line matches `item=`, `get_value()` returns a non-NUL-terminated pointer to `efi_start()` (`split_string`, `s2w`, `simple_strtoul`, `place_string`), all of which read past `end`.
- Preconditions and Qubes defaults:
  - Requires direct UEFI boot via `efi_start()` with a `xen.cfg` file or embedded `.config` PE section whose final byte is not a control character (no trailing newline).
  - Under Qubes OS 4.3 defaults, Xen boots via GRUB2 Multiboot2 (`efi_multiboot2`), which does not load `xen.cfg` or call `pre_parse()`/`get_value()`.
- Duplicate search:
  - Newest upstream (`dev-qubes` at `119f9b8f47`): **already fixed** by upstream commit `df75f77092c1` ("EFI: avoid OOB config file reads", Apr 7, 2026) and follow-ups `4ff927133ebc` and `cf76c4b8c79f`, which allocate `PFN_UP(size + 1)` and write `file->str[file->size] = 0` in `read_file()` and `read_section()`.
  - Tree `r44`: **already fixed** (`boot.c:903, 944`); missing from `r43` (Xen 4.19.6).
  - `xsa-history.tsv`: no match (only XSA-273 touched `boot.c`).
  - Public tracker (`/srv/qubes-lab/tracker`): no existing mention of `pre_parse` or `get_value`.
- Ratings:
  - `defect: medium` — deterministic out-of-bounds read (and page fault if page-aligned) on a valid admin config file lacking a trailing newline; boot-only and already fixed in upstream/r44.
  - `trigger under Qubes defaults: low` — Qubes OS 4.3 defaults to GRUB2 Multiboot2 (`efi_multiboot2`); triggers only when direct `xen.efi` boot is configured with a `xen.cfg` lacking a trailing newline.

## LEAD X43-0115-05 | xen/common/efi/boot.c:1249 | code-note: efi_exit_boot() calls printk() in UEFI physical mode before Xen stack/per-CPU/paging init when SetVirtualAddressMap() fails

- Classification: `code-note` (not security; early UEFI boot error path, trusted firmware).
- Entry point and call chain:
  - GRUB2 Multiboot2 UEFI entry `head.S:357` -> `efi_multiboot2()` (`xen/arch/x86/efi/efi-boot.h:914`) -> `efi_exit_boot()` (`xen/common/efi/boot.c:1245-1252`), OR
  - Direct UEFI PE entry `efi_start()` (`boot.c:1567`) -> `efi_exit_boot()` (`boot.c:1245-1252`)
  - On `status != EFI_SUCCESS`: `boot.c:1249` -> `printk()` (`xen/drivers/char/console.c:969`) -> `vprintk_common()` (`console.c:914`) -> `rspin_lock(&console_lock)` (`console.c:926`, `spinlock.c:511`) / `this_cpu(state)` (`console.c:927`) / `__putstr()` -> `conring_puts()` (`console.c:333`) & `tasklet_schedule()` (`console.c:788`).
- Defect in plain code terms:
  - Under `CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y`, `efi_exit_boot()` calls `efi_rs->SetVirtualAddressMap(...)` and on error calls `printk()`:
    ```c
    status = efi_rs->SetVirtualAddressMap(efi_memmap_size, efi_mdesc_size,
                                          mdesc_ver, efi_memmap);
    if ( status != EFI_SUCCESS )
    {
        printk(XENLOG_ERR "EFI: SetVirtualAddressMap() failed (%#lx), disabling runtime services\n",
               status);
        __clear_bit(EFI_RS, &efi_flags);
    }
    ```
  - This is the only `printk()` call in the pre-`__start_xen()` EFI boot path. At this point Xen is still running in UEFI 1:1 physical mode on UEFI's stack before `efi_arch_post_exit_boot()` (in `efi_start`) or `head.S` -> `trampoline_setup` -> `__start_xen()` (in `efi_multiboot2`), so Xen's stack layout (`struct cpu_info`), per-CPU offsets, page tables, and console/tasklet subsystems are not initialized:
    1. `rspin_lock(&console_lock)` and `this_cpu(state)` invoke `smp_processor_id()` and `get_per_cpu_offset()`, which expand to `get_cpu_info()->processor_id` and `get_cpu_info()->per_cpu_offset` (`xen/arch/x86/include/asm/current.h:84, 102, 105`). `get_cpu_info()` masks UEFI's arbitrary `rsp` to a 32 KiB `STACK_SIZE` boundary and reads arbitrary UEFI stack or adjacent memory as `processor_id` and `per_cpu_offset`, causing wild-pointer read/write when `vprintk_common()` reads/writes `state->continued` and `state->do_print` (`console.c:934-952`).
    2. In the `efi_multiboot2()` path (default Qubes boot), `conring` (`console.c:111`, initialized statically to link-time `_conring` in high virtual space `__XEN_VIRT_START`) has not been relocated and is unmapped in UEFI's 1:1 page tables, causing an immediate page fault in `conring_puts()` (`console.c:333`).
    3. `__putstr()` also calls `tasklet_schedule(&notify_dom0_con_ring_tasklet)` (`console.c:788`, since `console_locks_busted` is initially `false`), accessing uninitialized per-CPU tasklet lists and softirq state.
  - Instead of cleanly clearing `EFI_RS` and continuing boot, hitting this error path causes wild memory accesses and crashes early boot.
- Preconditions and Qubes defaults:
  - `CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y` is enabled in Qubes OS 4.3 (`r43/xen/.config:81`) and 4.4 (`r44/xen/.config:81`).
  - `efi_exit_boot()` executes on every default Qubes UEFI boot via `efi_multiboot2()`.
  - Reaching line 1249 requires `efi_rs->SetVirtualAddressMap()` to return non-`EFI_SUCCESS` — either due to a UEFI firmware error, or whenever a user enables Qubes's `/noexitboot` or `noexitboot=1` option (Qubes patches 200 and 202), which skips `ExitBootServices()` so UEFI `SetVirtualAddressMap()` returns `EFI_UNSUPPORTED`.
- Duplicate search:
  - Newest upstream (`dev-qubes` at `119f9b8f47`, `xen/common/efi/boot.c:1419-1425`): unfixed (same `printk()` call; commit `c16b0e5273` only changed `#ifdef` to `IS_ENABLED()`).
  - Tree `r44` (`xen/common/efi/boot.c:1414-1420`): unfixed (identical).
  - `xsa-history.tsv`: no match (only XSA-273 touched `boot.c`).
  - Public tracker (`/srv/qubes-lab/tracker`): no existing mention of `efi_exit_boot` or `SetVirtualAddressMap`.
- Ratings:
  - `defect: medium` — wild-pointer dereference (`get_cpu_info()->per_cpu_offset`) and unmapped high-address `conring` write crashing early boot on an error path intended to gracefully disable `EFI_RS`; boot-only.
  - `trigger under Qubes defaults: low` — `CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y` is enabled by default in Qubes and `efi_exit_boot()` runs on every UEFI boot, but the error branch only fires when firmware fails `SetVirtualAddressMap()` or when the non-default Qubes `noexitboot` option is enabled.
