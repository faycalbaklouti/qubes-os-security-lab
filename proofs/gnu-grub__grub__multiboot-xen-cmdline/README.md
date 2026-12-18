# GRUB: two mailed loader fixes, booted end to end

The tests booted stock and patched GNU GRUB master, 2.18~rc1, for both patches mailed to grub-devel on 12 December 2026. Patch 1 makes the Multiboot ELF loader reject a segment whose file size is larger than its memory size, or whose end wraps around in 32 bits. On stock GRUB both malformed segments overwrote memory past the allocation. Under BIOS GRUB then panicked. Under UEFI one overwrite went unreported, and a later check caught the other. With patch 1, GRUB rejected both and the memory stayed untouched. Patch 2 fixes the allocation failure checks in the Xen command-line parser.

No claim in the mailed series was contradicted. The Xen boots showed one detail that user-space sanitizer harnesses do not: In the `i386-xen_pvh` and `x86_64-xen` builds of GRUB, address `0x00000000` is mapped writable. In unpaged 32-bit PVH mode it is physical page 0. In 64-bit PV mode it is the `.text` page of `_start` in GRUB itself, which `map_all_pages()` maps RWX. So when an element allocation in `grub_parse_xen_cmdline()` fails on stock GRUB, the unchecked `NULL` write does not fault. It overwrites address `0x00000000` and GRUB continues booting. On `x86_64-xen` that clobbers `_start`, and on a bare flag it leaks `_start` machine-code bytes into an exported environment variable. With patch 2, GRUB leaves `0x00000000` untouched, exports no partial variables and prints the out-of-memory error before its prompt.

The series went to `grub-devel@lists.freedesktop.org` as an anonymous `[RFC PATCH 0/2]` without `Signed-off-by:`, asking a maintainer to carry it. Its cover letter is `<179706402945.2837119.16591537542667985791@proton.me>`. The list holds mail from non-subscribers for moderation, and on 14 Dec Mike Gilbert noted that the 12 Dec mails had not reached it. The reply to him that day, copied to the list, links the two files in `patches/` (`<179727747843.1831410.13130158402030521429@proton.me>`). [`patches/`](patches/) contains both `git format-patch` files.

## Versions and test systems

- GRUB upstream base: `3f18b9a4954a7cf57c9e8bef5243c5365c4f934b` (`Release 2.18~rc1`, `gitlab.freedesktop.org/gnu-grub/grub` `master`).
- Patch 1 commit: `2aaa6386ed8deb3d3ad5d7b5d91c3075321ce70f` (`loader/multiboot_elfxx: Reject p_filesz > p_memsz and wrapping segments`).
- Patch 2 commit: `98e38ddfa7aca45bc6392f056749d93865f6fe7f` (`kern/xen/cmdline: Fix allocation failure checks`).
- Compiler and ISO tools: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`, `xorriso 1.5.6`, `gnulib 9f48fb992a3d7e96610c4ce8be969cff2d61a01b`.
- Patch 1 ran in `QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.18)` with KVM (`-enable-kvm -m 256M -smp 1`) and `ovmf 2024.02-2ubuntu0.10` (`/usr/share/ovmf/OVMF.fd`). The KVM host had `/sys/kernel/mm/ksm/run = 1`. The test checked memory bounds, not timing or side channels.
- Patch 2 ran on Qubes OS 4.3.2 on x86_64 bare metal, Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, with dom0 `/sys/kernel/mm/ksm/run = 0` (KSM off).

## Build configurations

All eight builds (stock and patched for four targets) shared these configure flags:

```sh
./bootstrap --gnulib-srcdir=/path/to/gnulib --skip-po --no-git
./configure --target=i386   --with-platform=pc      --disable-werror --prefix=$PWD/inst
./configure --target=x86_64 --with-platform=efi     --disable-werror --prefix=$PWD/inst
./configure --target=i386   --with-platform=xen_pvh --disable-werror --prefix=$PWD/inst
./configure --target=x86_64 --with-platform=xen     --disable-werror --prefix=$PWD/inst
make -j6 && make install
```

In `configure.ac`, `--target=x86_64 --with-platform=xen_pvh` normalizes `target_cpu` to `i386` (`i386-xen_pvh`), which matches how Qubes OS builds `pvgrub2-pvh`.

## Patch 1: `loader/multiboot_elfxx`, booted with BIOS and UEFI in QEMU

### Test images

The images come from `src/mb.S`, `src/mb.ld` and `src/mk_variants.c`:

1. `kernel-normal.elf`, case a, is a normal ELF32 kernel for Multiboot 1 and Multiboot 2. It has two 4 KiB `PT_LOAD` segments. The first, `.text`, is at `0x04000000..0x04000fff` with the entry point `0x04000040`. It holds both a Multiboot 1 header and a Multiboot 2 header with `MULTIBOOT_HEADER_TAG_RELOCATABLE` `min_addr=0x04000000, max_addr=0x04002000, align=0x1000, preference=LOW`. The second, `.data`, is at `0x04001000..0x04001fff`. When booted, the kernel initializes COM1 at `0x3f8` and prints `MB_TEST_KERNEL_OK magic=0x2badb002` under Multiboot 1 or `MB_TEST_KERNEL_OK magic=0x36d76289` under Multiboot 2.
2. `kernel-filesz.elf`, case b, has `p_filesz > p_memsz`. It is identical to `kernel-normal.elf` except that `PT_LOAD[1]` has `p_memsz = 0x1000`, which is `[0x04001000, 0x04002000)`, and `p_filesz = 0x2000`. Bytes `0x1000..0x1fff` of its file data are filled with `"OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB"`. The guard bytes inspected just past `PT_LOAD[1]` are `0x04002000..0x0400203f`.
3. `kernel-wrap.elf`, case c, makes `p_paddr + p_memsz` wrap in 32 bits. It is identical to `kernel-normal.elf` except that `PT_LOAD[1]` at `p_paddr = 0x04001000` has `p_filesz = 0x1000` and `p_memsz = 0xfc000000`. So `p_filesz <= p_memsz`, while `(uint32_t)0x04001000 + (uint32_t)0xfc000000 == 0x00001000 < 0x04001000`. The file data of `PT_LOAD[1]` is filled with `"OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC"`. In `multiboot2` relocatable mode, `highest_load` stays `0x04001000`, so GRUB allocates only `load_size = 0x1000` bytes, `[0x04000000, 0x04001000)`, and then reads `PT_LOAD[1]` into `0x04001000..0x04001fff`. The guard bytes inspected just past the `0x1000`-byte allocation are `0x04001000..0x0400103f`.

Each build's `grub-mkrescue` produced a bootable ISO:

```sh
$INST/bin/grub-mkrescue -d $INST/lib/grub/i386-pc -o grub-i386-pc.iso isoroot
$INST/bin/grub-mkrescue --fonts="" -d $INST/lib/grub/x86_64-efi -o grub-x86_64-efi.iso isoroot
```

Before each malformed load, GRUB filled the 64 bytes just past the allocated segment (`0x04002000` for case b, `0x04001000` for case c) with `0xdeadbeef` through `write_dword`. QEMU monitor `xp /16wx` and `pmemsave` (`pre.bin`) checked them. Then GRUB ran the `multiboot` or `multiboot2` command, and the same physical address was dumped again (`post.bin`).

### Results

Commands:

- (a) normal, Multiboot 1: `multiboot /boot/kernel-normal.elf; boot`
- (a) normal, Multiboot 2: `multiboot2 /boot/kernel-normal.elf; boot`
- (b) `p_filesz > p_memsz`: `multiboot /boot/kernel-filesz.elf`
- (c) 32-bit wrap, Multiboot 2 relocatable: `multiboot2 /boot/kernel-wrap.elf`
- (c-mb1) 32-bit wrap, Multiboot 1 at a fixed address: `multiboot /boot/kernel-wrap.elf`

`i386-pc`, BIOS:

| Case | Stock `3f18b9a4954a` | Patched (`+ 2aaa6386e`) |
|---|---|---|
| (a) normal MB1 | boots, prints `MB_TEST_KERNEL_OK magic=0x2badb002` | the same |
| (a) normal MB2 | boots, prints `MB_TEST_KERNEL_OK magic=0x36d76289` | the same |
| (b) `p_filesz > p_memsz` | overwrites `0x04002000` from `0xdeadbeef` to `"OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB"`, corrupts the `grub_mm` header and panics: `free magic is broken at 0x4002000: 0x465f425f` | rejects with `error: invalid ELF segment size.`, stays at `grub>`, `0x04002000` remains `0xdeadbeef` |
| (c) 32-bit wrap, MB2 | allocates `0x1000` bytes, overwrites `0x04001000` from `0xdeadbeef` to `"OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC"` and panics: `free magic is broken at 0x4001000: 0x575f435f` | rejects with `error: invalid ELF segment size.`, stays at `grub>`, `0x04001000` remains `0xdeadbeef` |
| (c-mb1) 32-bit wrap, MB1 | fails later in the relocator (`address is out of range`) | rejects up front with `error: invalid ELF segment size.`, stays at `grub>` |

`x86_64-efi`, OVMF:

| Case | Stock `3f18b9a4954a` | Patched (`+ 2aaa6386e`) |
|---|---|---|
| (a) normal MB1 | boots, prints `MB_TEST_KERNEL_OK magic=0x2badb002` | the same |
| (a) normal MB2 | boots, prints `MB_TEST_KERNEL_OK magic=0x36d76289` | the same |
| (b) `p_filesz > p_memsz` | silently overwrites `0x04002000` from `0xdeadbeef` to `"OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB"`, with no error reported | rejects with `error: invalid ELF segment size.`, stays at `grub>`, `0x04002000` remains `0xdeadbeef` |
| (c) 32-bit wrap, MB2 | overwrites `0x04001000` from `0xdeadbeef` to `"OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC"` before the `.bss` check (`memory being set is larger than allocated memory`) | rejects up front with `error: invalid ELF segment size.`, stays at `grub>`, `0x04001000` remains `0xdeadbeef` |
| (c-mb1) 32-bit wrap, MB1 | fails later in the relocator (`out of memory`) | rejects up front with `error: invalid ELF segment size.`, stays at `grub>` |

### Key QEMU serial and monitor traces

`i386-pc`, case (b), `p_filesz > p_memsz`. The logs are in `multiboot/stock-pc-filesz/` and `multiboot/patched-pc-filesz/`:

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

`x86_64-efi` on OVMF, case (c), the 32-bit wrap. The logs are in `multiboot/stock-efi-wrap/` and `multiboot/patched-efi-wrap/`:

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

- `screenshots/stock-i386-pc-filesz.png` and `screenshots/patched-i386-pc-filesz.png`
- `screenshots/stock-i386-pc-wrap.png` and `screenshots/patched-i386-pc-wrap.png`

## Patch 2: `kern/xen/cmdline`, booted as PVH and PV guests on bare-metal Xen 4.19.6

### Images and test hook

Standalone GRUB kernel binaries for Xen PVH, `i386-xen_pvh`, and for Xen PV, `x86_64-xen`, were built with `grub-mkimage`, the same way Qubes OS packages `pvgrub2-pvh` and `pvgrub2`:

```sh
tar cf memdisk.tar grub-xen.cfg
$INST/bin/grub-mkimage -O i386-xen_pvh -o grub-i386-xen_pvh.bin \
  -c grub-bootstrap.cfg -m memdisk.tar -d $INST/lib/grub/i386-xen_pvh $INST/lib/grub/i386-xen_pvh/*.mod
$INST/bin/grub-mkimage -O x86_64-xen -o grub-x86_64-xen.bin \
  -c grub-bootstrap.cfg -m memdisk.tar -d $INST/lib/grub/x86_64-xen $INST/lib/grub/x86_64-xen/*.mod
```

Heap exhaustion during `grub_parse_xen_cmdline()` cannot be triggered from outside on a fresh 64 MiB guest heap. So the same 37-line test hook was added to `grub-core/kern/xen/cmdline.c` in both builds (`src/e2e-hook.c`, with the diff for each build in `src/`). When `e2e_fail_alloc=N` is on the Xen guest command line, the Nth allocator call in `cmdline.c` logs `-> INJECTED FAILURE`, calls `grub_error(GRUB_ERR_OUT_OF_MEMORY, "e2e injected allocation failure")` and returns `NULL`. Without `e2e_fail_alloc`, the hook does nothing.

The embedded `(memdisk)/grub-xen.cfg` (`src/grub-xen.cfg`) prints the exported `xen_grub_env_*` variables, dumps the first 32 bytes at address `0x00000000` with `hexdump -s 0 -n 32 (mem)`, and drops to the interactive `grub>` prompt. Each image was booted in a throwaway qube on Qubes OS 4.3.2 with Xen `4.19.6`, as PVH with `virt_mode=pvh` or as PV with `virt_mode=pv`. `/var/log/xen/console/guest-<qube>.log` was kept for each boot.

### Results

All injected runs use the command line `e2e_fail_alloc=N xen_grub_env_alpha=hello xen_grub_env_beta=world xen_grub_env_flag`, where:

- Allocation `#16` is `param_keys[0] = grub_malloc(19)` for `xen_grub_env_alpha=hello`.
- Allocation `#17` is `param_vals[0] = grub_malloc(6)` for `xen_grub_env_alpha=hello`.
- Allocation `#21` is `param_vals[2] = grub_zalloc(2)` for bare flag `xen_grub_env_flag`.

The normal boot uses `xen_grub_env_alpha=hello xen_grub_env_beta='two words' xen_grub_env_flag ignored_key=99`, without injection.

PVH, `i386-xen_pvh`:

| Case | Stock `3f18b9a4954a` + hook | Patched (`+ 98e38ddfa`) + hook |
|---|---|---|
| normal boot | exports `alpha=hello`, `beta=two words`, `flag=1`; `0x0` is all zeroes; reaches `grub>` | the same |
| `e2e_fail_alloc=16` (`param_keys[0]` NULL) | writes `"xen_grub_env_alpha\0"` to physical address `0x00000000` (`78 65 6e 5f ...`) and continues parsing | leaves `0x00000000` all zeroes, exports nothing, prints `error: ... e2e injected allocation failure.`, reaches `grub>` |
| `e2e_fail_alloc=17` (`param_vals[0]` NULL) | writes `"hello\0"` to physical address `0x00000000` (`68 65 6c 6c 6f 00`) and exports `alpha=hello` from `0x0` | leaves `0x00000000` all zeroes, exports nothing, prints the error, reaches `grub>` |
| `e2e_fail_alloc=21` (`param_vals[2]` NULL on the flag) | writes `'1'` (`0x31`) to physical address `0x00000000` and exports `flag=1` from `0x0` | leaves `0x00000000` all zeroes, exports nothing, prints the error, reaches `grub>` |

PV, `x86_64-xen`:

| Case | Stock `3f18b9a4954a` + hook | Patched (`+ 98e38ddfa`) + hook |
|---|---|---|
| normal boot | exports `alpha=hello`, `beta=two words`, `flag=1`; `_start` at `0x0` intact (`48 8d 24 25 ...`); reaches `grub>` | the same |
| `e2e_fail_alloc=16` (`param_keys[0]` NULL) | overwrites the GRUB `_start` code at `0x00000000` (`48 8d 24 25 ...` becomes `"xen_grub_env_alpha\0"`) | leaves `_start` at `0x00000000` intact (`48 8d 24 25 ...`), exports nothing, prints the error, reaches `grub>` |
| `e2e_fail_alloc=17` (`param_vals[0]` NULL) | overwrites the GRUB `_start` code at `0x00000000` (`"hello\0"`) and exports `alpha=hello` | leaves `_start` at `0x00000000` intact, exports nothing, prints the error, reaches `grub>` |
| `e2e_fail_alloc=21` (`param_vals[2]` NULL on the flag) | writes `'1'` (`0x31`) over the first byte of `_start` at `0x0` without a NUL, and exports `_start` machine code: `ENV xen_grub_env_flag=1?$%` (`31 8d 24 25 00`) | leaves `_start` at `0x00000000` intact, exports nothing, prints the error, reaches `grub>` |

A caveat on `e2e_fail_alloc=3` (`xen/*-fail3.console.log`). In `src/e2e-hook.c`, `#define grub_realloc(p, s) (e2e_fail(...) ? NULL : grub_realloc(p, s))` uses the ternary `?:` operator, which skips the evaluation of `s` (`++ps->words_count * sizeof(char *)`) when `e2e_fail` returns `1`. So `fail3` tested a clean early return, not the cleanup loop after the pre-incremented `ps->words_count`, on the live boot. The `NULL` dereference in that cleanup loop is shown by the C function-shim ASan harness instead ([`work/H2-public-fixes/logs/grub-harness.out`](../../work/H2-public-fixes/logs/grub-harness.out), allocations 3, 6, 9, 12, 15 and 20).

### Key Xen console traces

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

## Not tested

- ELF64 Multiboot images (`MULTIBOOT_LOAD_ELF64`) were not booted in QEMU. The booted Multiboot tests used 32-bit ELF (`Elf32_Phdr`), where both `p_filesz > p_memsz` and the 32-bit `p_paddr + p_memsz` wraparound apply. For ELF64, `p_filesz > p_memsz` goes through the same `multiboot_elfxx.c` template.
- Allocation failure in `kern/xen/cmdline.c` was injected with the `e2e_fail_alloc=N` hook in `cmdline.c`, because guest command lines are capped at `GRUB_XEN_MAX_GUEST_CMDLINE` (1024 bytes) and cannot exhaust a normal guest heap on their own.

## Files

- `patches/`: the two patches as `git format-patch` files.
- `multiboot/{stock,patched}-{pc,efi}-{normal-mb1,normal-mb2,filesz,wrap,wrap-mb1}/`: raw `serial.log`, raw QEMU monitor `monitor.log`, `pre.bin` and `post.bin` (`pmemsave` dumps), plus ANSI-stripped `serial.clean.txt` and `xp.clean.txt`.
- `screenshots/{stock,patched}-i386-pc-{filesz,wrap}.png`: full-framebuffer 720x400 QEMU `screendump` PNGs.
- `xen/{pvh,pv}-{stock,patched}-{normal,fail3,fail16,fail17,fail21}.{console.log,clean.txt,xl-list.txt,xl-dmesg.txt,qvm-start.log}` and `xen/xl-info.txt`: raw Xen guest console logs and domain metadata.
- `src/`: `mb.S`, `mb.ld`, `mk_variants.c`, `qemu_drive.c`, `e2e-hook.c`, `e2e-hook-{stock,patched}.diff`, `grub-xen.cfg`, `grub-bootstrap.cfg`.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
