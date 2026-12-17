# Xen 4.20 and earlier: an x86 PV guest can crash Xen with GNTTABOP_cache_flush

An x86 PV guest can crash Xen, and with it every domain on the host. The guest asks `GNTTABOP_cache_flush` to clean one byte of its own page at a non-zero offset. On x86, Xen 4.20 and earlier then flush a whole page starting at that offset. The flush runs into the next page of the Xen direct map, and Xen takes a fatal page fault when nothing maps that page.

Security grounds, under the Xen threat model: the attacker is the kernel of an unprivileged x86 PV guest. It controls only its own memory and the hypercall arguments, and needs no device, no I/O permission and no other domain. It crosses the guest to hypervisor boundary: Xen panics and the host goes down. The precondition is a release build of Xen 4.20 or older and a guest that owns the last page of a RAM region whose next page Xen doesn't map. The guest can get such pages by asking for memory below a chosen address. I crashed the release build that Qubes OS 4.3 ships this way, from a PV guest that knew nothing about the host memory map.

For Qubes OS this is denial of service only, which Qubes OS doesn't count as a security issue. The attacker there would be root in a PV qube, which isn't the default mode, or code in the device-model stub domain of an HVM qube after a QEMU compromise.

## Result

| Hypervisor | Guest | Result |
|---|---|---|
| `xen-hypervisor-4.19.6-9.fc41`, as shipped | blind test: offset 4095 on each own page, then on 256 new pages below 16 MiB | Xen: `FATAL PAGE FAULT`, faulting address `ffff83000080b000`, host reset |
| same | control: same steps at offset 0 | every flush returns 0, Xen keeps running |
| 4.19.6-9 built from the same source, unmodified | blind test | same crash, same faulting address |
| 4.19.6-9 with [5642a6055c](https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=5642a6055c26a4000824d7d29d7ff78cdb087466) backported | blind test | the operation returns -38 (`-ENOSYS`), Xen keeps running |

All four runs used the same nested VM: QEMU q35 with OVMF and S3 enabled, 4 vCPUs and 3 GiB, under KVM with KSM off in the outer host. In that memory map, RAM at `0x808000-0x80afff` is followed by ACPI NVS at `0x80b000` ([maps/uefi-s3on-efi-ram-map.txt](maps/uefi-s3on-efi-ram-map.txt)). The guest got page `0x80a` among 70 pages below 16 MiB, and the flush faulted on the first byte of `0x80b`.

The decisive lines of the shipped build ([logs/H5-shipped-release-uefi-s3on-low-offset4095.serial.txt](logs/H5-shipped-release-uefi-s3on-low-offset4095.serial.txt)):

```
pass 2: 70 new pages below 16 MiB
pass 2: got mfn 0x80a (last page of a RAM region), flushing it at offset 4095
(XEN) ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) RIP:    e008:[<ffff82d040301dc0>] cache_flush+0x40/0x70
(XEN) RFLAGS: 0000000000010293   CONTEXT: hypervisor (d1v0)
(XEN) rax: ffff83000080bfff   rbx: 0000000000000401   rcx: 000000000000003f
(XEN) rdx: 0000000000000040   rsi: 0000000000001000   rdi: ffff83000080b000
(XEN) r12: ffff83000080afff   r13: 0000000000000000   r14: 0000000000000000
(XEN) Xen call trace:
(XEN)    [<ffff82d040301dc0>] R cache_flush+0x40/0x70
(XEN)    [<ffff82d040302050>] S flush_area_local+0x260/0x2c0
(XEN)    [<ffff82d040225968>] S do_grant_table_op+0x818/0x17c0
(XEN)    [<ffff82d0402ee633>] S pv_hypercall+0x2e3/0x400
(XEN)  L1[0x00b] = 0000000000000000 ffffffffffffffff
(XEN) FATAL PAGE FAULT
(XEN) Faulting linear address: ffff83000080b000
```

The flush starts at the address in `r12`: page `0x80a` in the direct map, plus 4095. It ends 4096 bytes later, at the address in `rax`. The faulting cache line in `rdi` is the first byte of page `0x80b`, and the page walk shows no mapping for it. The symbols shipped in the same package place the faulting instruction on line 292 of `xen/arch/x86/flushtlb.c`, the `CLFLUSH` loop.

## Cause

`_cache_flush()` checks that offset plus length fits in the page. It then maps the page and adds the offset. The x86 helpers it calls next don't keep that sub-page range. They ask `flush_area_local()` for a cache flush of order 0, which covers every cache line from the start address to 4096 bytes later. So any offset from 1 to 4095 also flushes lines of the next page. `CLFLUSH` faults like a load on an unmapped address, and the loop has no exception fixup.

The function is in `xen/common/grant_table.c`. The x86 helpers are in `xen/arch/x86/include/asm/flushtlb.h`. The loop is `cache_flush()` in `xen/arch/x86/flushtlb.c`. The code is the same on the stable-4.18, stable-4.19 and stable-4.20 branches, and the x86 helpers date from Xen 4.5 in 2014. Xen 4.21 and later aren't affected, because 5642a6055c makes the operation Arm-only. HVM and PVH guests can't reach it, since their grant-table hypercall allows only eight other operations.

## When a release build crashes

A release build reaches the guest page through the direct map, and the next page is usually mapped too. It isn't after the last page of a RAM region when the next range is neither RAM nor an EFI runtime region. Three observations limit which pages that leaves:

- Xen maps EFI runtime regions into the direct map. On the same layout, the guest owned pages `0x7ed3e` and `0x7f8ec`, which end RAM regions followed by EFI runtime data. Both flushes at offset 4095 returned 0 ([logs/H3-shipped-release-uefi-s3on-allmem-offset4095.serial.txt](logs/H3-shipped-release-uefi-s3on-allmem-offset4095.serial.txt)).
- Some of those pages are out of reach. With SeaBIOS, the guest held 630,016 pages and flushed each at offset 4095, and Xen kept running ([logs/A2-shipped-release-offset4095.serial.txt](logs/A2-shipped-release-offset4095.serial.txt)). No domain owned the last page below the reserved range of the firmware at the top of low memory: an aligned flush of it returned `-EPERM` ([logs/G1-shipped-release-bios-probe.serial.txt](logs/G1-shipped-release-bios-probe.serial.txt)). The guest didn't get it either when it asked for 256 pages below 2 GiB ([logs/S1-shipped-release-bios-low31-offset4095.serial.txt](logs/S1-shipped-release-bios-low31-offset4095.serial.txt)). So Xen probably holds that page itself.
- A guest can still reach the pages that remain. Any guest can give `XENMEM_increase_reservation` an address limit. The test used the default 1 MiB of headroom that libxl gives a PV guest to ask for 256 pages below 16 MiB, and got 70, among them `0x80a`.

Debug builds map the page through the per-domain map cache instead, and the next slot is usually empty. A debug build of the same source crashed on the first page the guest flushed, at `ffff82004000e000` in the map cache ([logs/C-selfbuilt-debug-offset4095.serial.txt](logs/C-selfbuilt-debug-offset4095.serial.txt)). Debug builds aren't security supported, so that run is supporting evidence only.

## How to reproduce

1. Copy the three test directories in `poc/` into the `tests` directory of XTF (upstream commit 453490df6f65) and build them:

   ```
   make TESTS="$PWD/tests/exp-u67-ver-cflush $PWD/tests/exp-u67-ver-cflush-ctl $PWD/tests/exp-u67-ver-cflush-blind"
   ```

   The blind test uses no knowledge of the host. The other two also print which region-end pages of this lab's memory map the guest owns.
2. Put the test binaries into a dom0 initramfs with the Xen toolstack and [poc/lab/init](poc/lab/init) as its init. The init creates one PV guest with all free memory but 4 MiB. The dom0 command line names the test, for example `u67test=exp-u67-ver-cflush-blind`.
3. Boot Xen with that dom0 in QEMU q35 with OVMF and S3 enabled. [poc/lab/run_one.sh](poc/lab/run_one.sh) builds the GRUB image and starts QEMU. Its environment variables select the dom0 kernel, the initramfs and S3. Xen ran with the Qubes OS default options plus a serial console:

   ```
   dom0_mem=min:512M dom0_mem=max:512M dom0_max_vcpus=2 ucode=scan smt=off
   gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 loglvl=all guest_loglvl=all
   ```

Run H8 repeated the blind crash with the tests built from `poc/` as published, and [test-binaries-H8.txt](test-binaries-H8.txt) has their hashes. The earlier runs used a build that lacked one probe address and printed the address limit in other words. Versions and hashes of every binary are in [versions.txt](versions.txt). The fixed build used [backport-5642a6055c-to-4.19.6-9.diff](backport-5642a6055c-to-4.19.6-9.diff).

## Not covered

- I didn't run this on bare metal. The two bare-metal Qubes OS hosts of this audit have RAM regions that end before small reserved ranges. Their logs don't show whether those ranges are EFI runtime regions, which Xen would map.
- I didn't boot Xen 4.18 or 4.20. I only read their code.
- I didn't run a 32-bit PV guest, which reaches the same code through the compat grant-table path.
- I didn't try `XENMEM_exchange` as a way to get low pages without headroom.
- The control and fixed runs show that a PV guest still starts, prints to its console and shuts down. I didn't test other grant-table operations on the fixed build.
- OVMF with S3 enabled doesn't boot with the Qubes OS dom0 kernel. That kernel loads at 2 to 64 MiB, and OVMF puts ACPI NVS at 8 MiB ([logs/E-shipped-release-uefi-offset4095.serial.txt](logs/E-shipped-release-uefi-offset4095.serial.txt)). So the S3-on runs used an Ubuntu 7.0 kernel as dom0, which loads at 16 MiB.

## Files

| File | What it holds |
|---|---|
| `logs/H5-*`, `logs/H7-*`, `logs/H8-*` | crash of the shipped build, with the region-end probe and blind |
| `logs/H6-*` | control at offset 0 on the shipped build |
| `logs/R1-*`, `logs/D2-*` | the same source without and with the backport |
| `logs/H3-*`, `logs/A2-*`, `logs/B2-*`, `logs/G1-*`, `logs/S1-*` | runs where the next page was mapped or the guest owned no region-end page |
| `logs/C-*` | debug build |
| `logs/E-*` | the S3-on boot that failed with the Qubes OS dom0 kernel |
| `maps/` | the EFI and E820 memory maps Xen printed, and the EFI descriptor types |
| `poc/` | test sources, dom0 init and the run script |

Models used: finding by Gemini 4 Neon and Gemini 4 Carbon, verification, tests and this page by Claude Opus 5.5.
Written with AI assistance: AI models found and tested the bug and wrote this page, with no check by a person.
