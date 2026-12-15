# Booted GRUB End-to-End Proof for Two Mailed Loader Fixes

Both patches mailed to `grub-devel@lists.freedesktop.org` on 12 December 2026 (cover letter `<179706402945.2837119.16591537542667985791@proton.me>`) were built from GNU GRUB `master` (`3f18b9a4954a7cf57c9e8bef5243c5365c4f934b`, `2.18~rc1`) and booted end to end, comparing stock `3f18b9a4954a` against the patched tree.

No claim in the mailed series was contradicted. Booting the Xen targets showed one detail that user-space sanitizer harnesses do not show: in GRUB's `i386-xen_pvh` and `x86_64-xen` environments, address `0x00000000` is mapped writable (physical page 0 in unpaged 32-bit PVH mode, and GRUB's own `_start` `.text` page mapped RWX by `map_all_pages()` in 64-bit PV mode). When an element allocation in `grub_parse_xen_cmdline()` fails on stock GRUB, the unchecked `NULL` write does not fault; it overwrites address `0x00000000` (clobbering `_start` on `x86_64-xen` and leaking `_start` machine-code bytes into an exported environment variable on a bare flag) and continues booting. With patch 2 applied, address `0x00000000` is untouched, no partial variables are exported, and GRUB prints the out-of-memory error before reaching its prompt.

## Versions and Test Environments

| Item | Version / Value |
|---|---|
| GRUB upstream base | `3f18b9a4954a7cf57c9e8bef5243c5365c4f934b` (`Release 2.18~rc1`, `gitlab.freedesktop.org/gnu-grub/grub` `master`) |
| Patch 1 commit | `2aaa6386ed8deb3d3ad5d7b5d91c3075321ce70f` (`loader/multiboot_elfxx: Reject p_filesz > p_memsz and wrapping segments`) |
| Patch 2 commit | `98e38ddfa7aca45bc6392f056749d93865f6fe7f` (`kern/xen/cmdline: Fix allocation failure checks`) |
| Compiler / ISO tools | `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`, `xorriso 1.5.6`, `gnulib 9f48fb992a3d7e96610c4ce8be969cff2d61a01b` |
| QEMU / OVMF (Patch 1) | `QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.18)` with KVM (`-enable-kvm -m 256M -smp 1`), `ovmf 2024.02-2ubuntu0.10` (`/usr/share/ovmf/OVMF.fd`); KVM host `/sys/kernel/mm/ksm/run = 1` (functional memory-bounds test only; no timing or side-channel measurement) |
| Bare-metal Xen host (Patch 2) | Qubes OS 4.3.2 on x86_64 bare metal, Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`; dom0 `/sys/kernel/mm/ksm/run = 0` (KSM off) |

## Build Configurations

All eight builds (stock and patched across four targets) used identical configure flags:

```sh
./bootstrap --gnulib-srcdir=/path/to/gnulib --skip-po --no-git
./configure --target=i386   --with-platform=pc      --disable-werror --prefix=$PWD/inst
./configure --target=x86_64 --with-platform=efi     --disable-werror --prefix=$PWD/inst
./configure --target=i386   --with-platform=xen_pvh --disable-werror --prefix=$PWD/inst
./configure --target=x86_64 --with-platform=xen     --disable-werror --prefix=$PWD/inst
make -j6 && make install
```

Note: in `configure.ac`, `--target=x86_64 --with-platform=xen_pvh` normalizes `target_cpu` to `i386` (`i386-xen_pvh`), matching how Qubes OS builds `pvgrub2-pvh`.

---

## Patch 1: `loader/multiboot_elfxx` (`i386-pc` BIOS and `x86_64-efi` OVMF in QEMU)

### Test Images (`src/mb.S`, `src/mb.ld`, `src/mk_variants.c`)

1. `kernel-normal.elf` (case a, normal Multiboot1 + Multiboot2 ELF32 kernel): two 4 KiB `PT_LOAD` segments at `0x04000000..0x04000fff` (`.text`, entry `0x04000040`, containing both a Multiboot 1 header and a Multiboot 2 header with `MULTIBOOT_HEADER_TAG_RELOCATABLE` `min_addr=0x04000000, max_addr=0x04002000, align=0x1000, preference=LOW`) and `0x04001000..0x04001fff` (`.data`). When booted, it initializes COM1 (`0x3f8`) and prints `MB_TEST_KERNEL_OK magic=0x2badb002` (Multiboot 1) or `MB_TEST_KERNEL_OK magic=0x36d76289` (Multiboot 2).
2. `kernel-filesz.elf` (case b, `p_filesz > p_memsz`): identical to `kernel-normal.elf` except `PT_LOAD[1]` has `p_memsz = 0x1000` (`[0x04001000, 0x04002000)`) and `p_filesz = 0x2000`, with bytes `0x1000..0x1fff` of its file data filled with `"OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB"`. Guard bytes inspected just past `PT_LOAD[1]`: `0x04002000..0x0400203f`.
3. `kernel-wrap.elf` (case c, 32-bit `p_paddr + p_memsz` wrap): identical to `kernel-normal.elf` except `PT_LOAD[1]` at `p_paddr = 0x04001000` has `p_filesz = 0x1000` and `p_memsz = 0xfc000000` (`p_filesz <= p_memsz`, while `(uint32_t)0x04001000 + (uint32_t)0xfc000000 == 0x00001000 < 0x04001000`), with `PT_LOAD[1]` file data filled with `"OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC"`. In `multiboot2` relocatable mode, `highest_load` stays `0x04001000`, so GRUB allocates only `load_size = 0x1000` bytes (`[0x04000000, 0x04001000)`), then reads `PT_LOAD[1]` into `0x04001000..0x04001fff`. Guard bytes inspected just past the `0x1000`-byte allocation: `0x04001000..0x0400103f`.

Bootable ISOs were built with each build's own `grub-mkrescue`:

```sh
$INST/bin/grub-mkrescue -d $INST/lib/grub/i386-pc -o grub-i386-pc.iso isoroot
$INST/bin/grub-mkrescue --fonts="" -d $INST/lib/grub/x86_64-efi -o grub-x86_64-efi.iso isoroot
```

Before each malformed load, GRUB pre-filled the 64 bytes immediately past the allocated segment (`0x04002000` for case b, `0x04001000` for case c) with `0xdeadbeef` via `write_dword`, verified via QEMU monitor `xp /16wx` and `pmemsave` (`pre.bin`), ran the `multiboot`/`multiboot2` command, and re-dumped the same physical address (`post.bin`).

### Before / After Summary (Patch 1)

| Target | Test Case | Command | Stock `3f18b9a4954a` | Patched (`+ 2aaa6386e`) |
|---|---|---|---|---|
| `i386-pc` | (a) Normal MB1 | `multiboot /boot/kernel-normal.elf; boot` | Boots, prints `MB_TEST_KERNEL_OK magic=0x2badb002` | Boots, prints `MB_TEST_KERNEL_OK magic=0x2badb002` |
| `i386-pc` | (a) Normal MB2 | `multiboot2 /boot/kernel-normal.elf; boot` | Boots, prints `MB_TEST_KERNEL_OK magic=0x36d76289` | Boots, prints `MB_TEST_KERNEL_OK magic=0x36d76289` |
| `i386-pc` | (b) `p_filesz > p_memsz` | `multiboot /boot/kernel-filesz.elf` | Overwrites `0x04002000` (`0xdeadbeef` -> `"OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB"`), corrupts `grub_mm` header and panics: `free magic is broken at 0x4002000: 0x465f425f` | Rejects with `error: invalid ELF segment size.`, stays at `grub>`, `0x04002000` remains `0xdeadbeef` |
| `i386-pc` | (c) 32-bit wrap (MB2 relocatable) | `multiboot2 /boot/kernel-wrap.elf` | Allocates `0x1000` bytes, overwrites `0x04001000` (`0xdeadbeef` -> `"OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC"`), panics: `free magic is broken at 0x4001000: 0x575f435f` | Rejects with `error: invalid ELF segment size.`, stays at `grub>`, `0x04001000` remains `0xdeadbeef` |
| `i386-pc` | (c-mb1) 32-bit wrap (MB1 fixed) | `multiboot /boot/kernel-wrap.elf` | Fails later in relocator (`address is out of range`) | Rejects up front with `error: invalid ELF segment size.`, stays at `grub>` |
| `x86_64-efi` (OVMF) | (a) Normal MB1 | `multiboot /boot/kernel-normal.elf; boot` | Boots, prints `MB_TEST_KERNEL_OK magic=0x2badb002` | Boots, prints `MB_TEST_KERNEL_OK magic=0x2badb002` |
| `x86_64-efi` (OVMF) | (a) Normal MB2 | `multiboot2 /boot/kernel-normal.elf; boot` | Boots, prints `MB_TEST_KERNEL_OK magic=0x36d76289` | Boots, prints `MB_TEST_KERNEL_OK magic=0x36d76289` |
| `x86_64-efi` (OVMF) | (b) `p_filesz > p_memsz` | `multiboot /boot/kernel-filesz.elf` | Silently overwrites `0x04002000` (`0xdeadbeef` -> `"OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB"`) with no error reported | Rejects with `error: invalid ELF segment size.`, stays at `grub>`, `0x04002000` remains `0xdeadbeef` |
| `x86_64-efi` (OVMF) | (c) 32-bit wrap (MB2 relocatable) | `multiboot2 /boot/kernel-wrap.elf` | Overwrites `0x04001000` (`0xdeadbeef` -> `"OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC"`) before `.bss` check (`memory being set is larger than allocated memory`) | Rejects up front with `error: invalid ELF segment size.`, stays at `grub>`, `0x04001000` remains `0xdeadbeef` |
| `x86_64-efi` (OVMF) | (c-mb1) 32-bit wrap (MB1 fixed) | `multiboot /boot/kernel-wrap.elf` | Fails later in relocator (`out of memory`) | Rejects up front with `error: invalid ELF segment size.`, stays at `grub>` |

### Key Verbatim QEMU Serial & Monitor Traces (Patch 1)

`i386-pc`, case (b) `p_filesz > p_memsz` (`multiboot/stock-pc-filesz/` vs `multiboot/patched-pc-filesz/`):

```text
# Stock i386-pc serial:
grub> multiboot /boot/kernel-filesz.elf
466: out of range pointer: 0x5245564f
free magic is broken at 0x4002000: 0x465f425f

# Stock i386-pc QEMU monitor (xp /16wx 0x04002000 before and after):
0000000004002000: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
0000000004002010: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
--> after multiboot /boot/kernel-filesz.elf:
0000000004002000: 0x5245564f 0x574f4c46 0x465f425f 0x53454c49
0000000004002010: 0x54475f5a 0x4d454d5f 0x21215a53 0x42424242

# Patched i386-pc serial:
grub> multiboot /boot/kernel-filesz.elf
error: .../grub-core/loader/multiboot_elfxx.c:grub_multiboot_load_elf32:120:invalid ELF segment size.
grub> echo AFTER_LOAD_PROMPT_OK
AFTER_LOAD_PROMPT_OK
grub>

# Patched i386-pc QEMU monitor after load:
0000000004002000: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
0000000004002010: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
```

`x86_64-efi` (OVMF), case (c) 32-bit wrap (`multiboot/stock-efi-wrap/` vs `multiboot/patched-efi-wrap/`):

```text
# Stock x86_64-efi QEMU monitor (xp /16wx 0x04001000 before and after multiboot2 /boot/kernel-wrap.elf):
0000000004001000: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
0000000004001010: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
--> after multiboot2 /boot/kernel-wrap.elf:
0000000004001000: 0x5245564f 0x574f4c46 0x575f435f 0x5f504152
0000000004001010: 0x49423233 0x48505f54 0x21215244 0x43434343

# Patched x86_64-efi serial and QEMU monitor:
grub> multiboot2 /boot/kernel-wrap.elf
error: .../grub-core/loader/multiboot_elfxx.c:grub_multiboot_load_elf32:120:invalid ELF segment size.
grub> echo AFTER_LOAD_PROMPT_OK
AFTER_LOAD_PROMPT_OK
0000000004001000: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
0000000004001010: 0xdeadbeef 0xdeadbeef 0xdeadbeef 0xdeadbeef
```

Full-framebuffer 720x400 VGA captures from QEMU (`screendump`) are in `screenshots/`:
- `screenshots/stock-i386-pc-filesz.png` vs `screenshots/patched-i386-pc-filesz.png`
- `screenshots/stock-i386-pc-wrap.png` vs `screenshots/patched-i386-pc-wrap.png`

---

## Patch 2: `kern/xen/cmdline` (`i386-xen_pvh` and `x86_64-xen` on Bare-Metal Xen 4.19.6)

### Images and Test Hook (`src/e2e-hook.c`, `src/grub-xen.cfg`)

Standalone Xen PVH (`i386-xen_pvh`) and Xen PV (`x86_64-xen`) GRUB kernel binaries were built with `grub-mkimage` the same way Qubes OS packages `pvgrub2-pvh` and `pvgrub2`:

```sh
tar cf memdisk.tar grub-xen.cfg
$INST/bin/grub-mkimage -O i386-xen_pvh -o grub-i386-xen_pvh.bin \
  -c grub-bootstrap.cfg -m memdisk.tar -d $INST/lib/grub/i386-xen_pvh $INST/lib/grub/i386-xen_pvh/*.mod
$INST/bin/grub-mkimage -O x86_64-xen -o grub-x86_64-xen.bin \
  -c grub-bootstrap.cfg -m memdisk.tar -d $INST/lib/grub/x86_64-xen $INST/lib/grub/x86_64-xen/*.mod
```

Because heap exhaustion during `grub_parse_xen_cmdline()` cannot be triggered externally on a fresh 64 MiB guest heap, the exact same 37-line test hook (`src/e2e-hook.c`, diffs in `src/e2e-hook-stock.diff` and `src/e2e-hook-patched.diff`) was added to `grub-core/kern/xen/cmdline.c` in both builds. When `e2e_fail_alloc=N` is present on the Xen guest command line, the Nth allocator call in `cmdline.c` logs `-> INJECTED FAILURE`, calls `grub_error(GRUB_ERR_OUT_OF_MEMORY, "e2e injected allocation failure")`, and returns `NULL`. When `e2e_fail_alloc` is absent, the hook is inert.

The embedded `(memdisk)/grub-xen.cfg` prints the exported `xen_grub_env_*` variables, dumps the first 32 bytes at address `0x00000000` via `hexdump -s 0 -n 32 (mem)`, and drops to the interactive `grub>` prompt. Each image was booted in a throwaway PVH (`virt_mode=pvh`) or PV (`virt_mode=pv`) qube on Qubes OS 4.3.2 (Xen `4.19.6`), capturing `/var/log/xen/console/guest-<qube>.log`.

### Before / After Summary (Patch 2)

For command line `e2e_fail_alloc=N xen_grub_env_alpha=hello xen_grub_env_beta=world xen_grub_env_flag`:
- Allocation `#16` is `param_keys[0] = grub_malloc(19)` for `xen_grub_env_alpha=hello`.
- Allocation `#17` is `param_vals[0] = grub_malloc(6)` for `xen_grub_env_alpha=hello`.
- Allocation `#21` is `param_vals[2] = grub_zalloc(2)` for bare flag `xen_grub_env_flag`.

| Mode / Target | Test Case | Stock `3f18b9a4954a` (+ hook) | Patched (`+ 98e38ddfa` + hook) |
|---|---|---|---|
| PVH (`i386-xen_pvh`) | Normal (no injection): `xen_grub_env_alpha=hello xen_grub_env_beta='two words' xen_grub_env_flag ignored_key=99` | Exports `alpha=hello`, `beta=two words`, `flag=1`; `0x0` is all zeroes; reaches `grub>` | Identical (`alpha=hello`, `beta=two words`, `flag=1`; `0x0` all zeroes; reaches `grub>`) |
| PVH (`i386-xen_pvh`) | Injected `e2e_fail_alloc=16` (`param_keys[0]` NULL) | Writes `"xen_grub_env_alpha\0"` to physical address `0x00000000` (`78 65 6e 5f ...`) and continues parsing | Leaves `0x00000000` all zeroes, exports nothing, prints `error: ... e2e injected allocation failure.`, reaches `grub>` |
| PVH (`i386-xen_pvh`) | Injected `e2e_fail_alloc=17` (`param_vals[0]` NULL) | Writes `"hello\0"` to physical address `0x00000000` (`68 65 6c 6c 6f 00`) and exports `alpha=hello` from `0x0` | Leaves `0x00000000` all zeroes, exports nothing, prints error, reaches `grub>` |
| PVH (`i386-xen_pvh`) | Injected `e2e_fail_alloc=21` (`param_vals[2]` NULL on flag) | Writes `'1'` (`0x31`) to physical address `0x00000000` and exports `flag=1` from `0x0` | Leaves `0x00000000` all zeroes, exports nothing, prints error, reaches `grub>` |
| PV (`x86_64-xen`) | Normal (no injection) | Exports `alpha=hello`, `beta=two words`, `flag=1`; `_start` at `0x0` intact (`48 8d 24 25 ...`); reaches `grub>` | Identical (`alpha=hello`, `beta=two words`, `flag=1`; `_start` at `0x0` intact; reaches `grub>`) |
| PV (`x86_64-xen`) | Injected `e2e_fail_alloc=16` (`param_keys[0]` NULL) | Overwrites GRUB `_start` code at `0x00000000` (`48 8d 24 25 ...` -> `"xen_grub_env_alpha\0"`) | Leaves `_start` at `0x00000000` intact (`48 8d 24 25 ...`), exports nothing, prints error, reaches `grub>` |
| PV (`x86_64-xen`) | Injected `e2e_fail_alloc=17` (`param_vals[0]` NULL) | Overwrites GRUB `_start` code at `0x00000000` (`"hello\0"`) and exports `alpha=hello` | Leaves `_start` at `0x00000000` intact, exports nothing, prints error, reaches `grub>` |
| PV (`x86_64-xen`) | Injected `e2e_fail_alloc=21` (`param_vals[2]` NULL on flag) | Writes `'1'` (`0x31`) over first byte of `_start` at `0x0` without NUL, exporting `_start` machine code `ENV xen_grub_env_flag=1?$%` (`31 8d 24 25 00`) | Leaves `_start` at `0x00000000` intact, exports nothing, prints error, reaches `grub>` |

Caveat on `e2e_fail_alloc=3` (`xen/*-fail3.console.log`): in `src/e2e-hook.c`, `#define grub_realloc(p, s) (e2e_fail(...) ? NULL : grub_realloc(p, s))` uses the ternary `?:` operator, which short-circuits evaluation of `s` (`++ps->words_count * sizeof(char *)`) when `e2e_fail` returns `1`. As a result, `fail3` tested clean early return rather than the pre-incremented `ps->words_count` cleanup loop on the live boot; the `++ps->words_count` cleanup-loop NULL dereference remains verified by the C function-shim ASan harness (`H2-public-fixes/logs/grub-harness.out`, allocations 3, 6, 9, 12, 15, and 20).

### Key Verbatim Xen Console Traces (Patch 2)

`x86_64-xen` PV guest, `e2e_fail_alloc=16` and `e2e_fail_alloc=21` (`xen/pv-stock-fail16.console.log`, `xen/pv-stock-fail21.console.log`, `xen/pv-patched-fail16.console.log`):

```text
# Stock x86_64-xen normal boot (bytes at 0x00000000 are GRUB _start machine code):
GRUB_XEN_CONFIG_REACHED cpu=x86_64 platform=xen
ENV xen_grub_env_alpha=hello
ENV xen_grub_env_beta=two words
ENV xen_grub_env_flag=1
00000000  48 8d 24 25 00 30 41 00  48 89 35 21 10 42 00 48  |H.$%.0A.H.5!.B.H|
00000010  83 e4 f0 e8 50 56 00 00  f3 0f 1e fa ff 27 f3 0f  |....PV.......'..|

# Stock x86_64-xen with e2e_fail_alloc=16 (grub_strncpy writes through NULL over _start at 0x0):
E2E-HOOK alloc #16 malloc line 330 -> INJECTED FAILURE
...
00000000  78 65 6e 5f 67 72 75 62  5f 65 6e 76 5f 61 6c 70  |xen_grub_env_alp|
00000010  68 61 00 e8 50 56 00 00  f3 0f 1e fa ff 27 f3 0f  |ha..PV.......'..|

# Stock x86_64-xen with e2e_fail_alloc=21 (*param_vals[2] = '1' writes 0x31 to 0x0 and leaks _start bytes):
E2E-HOOK alloc #21 zalloc line 350 -> INJECTED FAILURE
...
ENV xen_grub_env_flag=1?$%
00000000  31 8d 24 25 00 30 41 00  48 89 35 21 10 42 00 48  |1.$%.0A.H.5!.B.H|

# Patched x86_64-xen with e2e_fail_alloc=16 (_start at 0x0 untouched, error printed, reaches grub>):
E2E-HOOK alloc #16 malloc line 333 -> INJECTED FAILURE
Welcome to GRUB!

error: .../grub-core/kern/xen/cmdline.c:e2e_fail:52:e2e injected allocation failure.
GRUB_XEN_CONFIG_REACHED cpu=x86_64 platform=xen
ENV xen_grub_env_alpha=
ENV xen_grub_env_beta=
ENV xen_grub_env_flag=
00000000  48 8d 24 25 00 30 41 00  48 89 35 21 10 42 00 48  |H.$%.0A.H.5!.B.H|
00000010  83 e4 f0 e8 50 56 00 00  f3 0f 1e fa ff 27 f3 0f  |....PV.......'..|
...
grub>
```

## Untested Scope

- ELF64 Multiboot images (`MULTIBOOT_LOAD_ELF64`) were not booted in QEMU; the booted Multiboot tests used 32-bit ELF (`Elf32_Phdr`), where both `p_filesz > p_memsz` and 32-bit `p_paddr + p_memsz` wraparound apply (`p_filesz > p_memsz` shares the exact same `multiboot_elfxx.c` template for ELF64).
- Allocation failure in `kern/xen/cmdline.c` was injected via the `e2e_fail_alloc=N` hook in `cmdline.c`, because guest command lines are capped at `GRUB_XEN_MAX_GUEST_CMDLINE` (1024 bytes) and cannot exhaust a normal guest heap on their own.

## Directory Layout of Raw Artifacts

- `multiboot/{stock,patched}-{pc,efi}-{normal-mb1,normal-mb2,filesz,wrap,wrap-mb1}/`: raw `serial.log`, raw QEMU monitor `monitor.log`, `pre.bin` and `post.bin` (`pmemsave` dumps), plus ANSI-stripped `serial.clean.txt` and `xp.clean.txt`.
- `screenshots/{stock,patched}-i386-pc-{filesz,wrap}.png`: full-framebuffer 720x400 QEMU `screendump` PNGs.
- `xen/{pvh,pv}-{stock,patched}-{normal,fail3,fail16,fail17,fail21}.{console.log,clean.txt,xl-list.txt,xl-dmesg.txt,qvm-start.log}` and `xen/xl-info.txt`: raw Xen guest console logs and domain metadata.
- `src/`: `mb.S`, `mb.ld`, `mk_variants.c`, `qemu_drive.c`, `e2e-hook.c`, `e2e-hook-{stock,patched}.diff`, `grub-xen.cfg`, `grub-bootstrap.cfg`.
