# Linux Xen `privcmd` fixes: `IOCTL_PRIVCMD_MMAP_RESOURCE` VMA validation/rollback and `mremap()` relocation rejection

Two Linux `drivers/xen/privcmd.c` robustness fixes, tested end to end in a Fedora 44 Xen PVH guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off), comparing unmodified `torvalds/linux` `c7e6e95444f8ce006354c276220cbcf1948d086a` (`7.4.0-rc6-gxprivstock`) against the same base and `.config` with the two commits applied (`7.4.0-rc6-gxprivpatched`). Neither bug crosses a domain boundary or has a demonstrated security impact under the Qubes OS threat model.

| Patch | What breaks without it | Unpatched (`7.4.0-rc6-gxprivstock`) | Patched (`7.4.0-rc6-gxprivpatched`) |
|---|---|---|---|
| `xen/privcmd: validate VMA geometry and roll back pages in privcmd_ioctl_mmap_resource()` | `privcmd_ioctl_mmap_resource()` accepts `kdata.addr != vma->vm_start` or `kdata.num` smaller than `vma_pages(vma)` and leaves `vma->vm_private_data` populated when `XENMEM_acquire_resource` fails; `munmap()` then reads past the smaller `pages[]` array and a second call hits `BUG_ON(vma->vm_private_data != NULL)` | Offset `addr` and `num=1` on a 16-page VMA reach Xen (`ESRCH`), then `munmap()` triggers `Oops: general protection fault` at `xen_free_unpopulated_pages+0x47/0x80` (`RDX=0xcccccccccccccccc` SLUB redzone); a second `num=16` call after `ESRCH` triggers `kernel BUG at drivers/xen/privcmd.c:462!` | Offset `addr` and `num=1` on a 16-page VMA fail immediately with `-EINVAL`; two `num=16` calls both fail cleanly with `-ESRCH` and `munmap()` succeeds with 0 warnings/Oops |
| `xen/privcmd: forbid relocating privcmd VMAs with mremap()` | Same-size whole-VMA `mremap(MREMAP_MAYMOVE \| MREMAP_FIXED)` returns early from `check_prep_vma()` (`new_len == old_len`) before the `VM_PFNMAP` check and skips `.may_split`, duplicating `vma->vm_private_data` into `new_vma` and freeing `pages[]` when closing the old VMA | `mremap()` succeeds (`moved=0x79cfa8dc2000`), then `munmap(moved)` triggers `Oops: general protection fault` at `xen_free_unpopulated_pages+0x47/0x80` (`RDX=0x6b6b6b6b6b6b6b6b` SLUB `POISON_FREE`) | `mremap()` fails with `-EINVAL`, leaving the original VMA intact; `munmap(src)` succeeds with 0 warnings/Oops |

## Who can trigger each bug

- Upstream Linux PVH/HVM domU default (`/dev/xen/privcmd` mode `0600 root:root`, `unrestricted=0`): without a XenStore `target` node, `privcmd` restricts open file descriptors to `target_domain = DOMID_IDLE` (`0x7fff`). Root inside the guest reaches both code paths by passing `dom = DOMID_IDLE` (the reproducer also explicitly restricts its descriptor via `IOCTL_PRIVCMD_RESTRICT` to `DOMID_IDLE`). In non-Qubes PVH driver domains or a PVH `dom0` running a deprivileged user-space device model that holds a restricted `privcmd` descriptor for its target guest, that local process reaches the same paths for its allowed `domid`. Xen rejects the foreign-domain hypercalls from an unprivileged guest (`-ESRCH`), so the effect stays inside the calling guest's kernel (`dom0` and sibling domains remain healthy).
- Qubes OS 4.3.2: `dom0` and device-model stubdomains run as PV domains, where `privcmd_close()` returns immediately without allocating or freeing a `pages[]` array, so neither memory-safety bug affects `dom0` or stubdomains. Inside PVH app qubes, `qubes-linux-utils` sets `/dev/xen/privcmd` to `0660 root:qubes`, allowing `root` or the default `user` (who is in group `qubes` and already has passwordless root in default AppVMs) to crash or corrupt only that same qube's kernel. No cross-qube, stubdomain, `dom0`, or hypervisor impact occurs.

## Environment, versions, and KSM state

- Stock test host: bare-metal Qubes OS 4.3.2 (`boot_id` `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), `xen-hypervisor-4.19.6-7.fc41.x86_64` (Xen `4.19.6`), `dom0` kernel `6.18.66-2.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`, KSM disabled (`/sys/kernel/mm/ksm/run=0`, `pages_shared=0`).
- Patched + GUI regression host: bare-metal Qubes OS 4.3.2 (`boot_id` `2b9452b8-8c8e-474c-81a2-e988c10e27da`), `xen-hypervisor-4.19.6-7.fc41.x86_64` (Xen `4.19.6`), `dom0` kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`, KSM disabled (`/sys/kernel/mm/ksm/run=0`, `pages_shared=0`). (Patched non-GUI checks also passed identically on the first bare-metal host.)
- Guest kernels: `7.4.0-rc6-gxprivstock` (unmodified `torvalds/linux` `c7e6e95444f8ce006354c276220cbcf1948d086a`) and `7.4.0-rc6-gxprivpatched` (`c7e6e95444f8` + the two `drivers/xen/privcmd.c` commits), built from the same KASAN-free configuration (`CONFIG_XEN_PVH=y`, `CONFIG_XEN_PRIVCMD=m`, `CONFIG_SLUB_DEBUG=y`, `CONFIG_DEBUG_VM=y`, `CONFIG_PAGE_POISONING=y`; booted with `slub_debug=FZPU loglevel=8`, because `CONFIG_KASAN=y` instruments early x86 Xen PVH boot prior to `kasan_early_init()`). `drivers/xen/privcmd.o` builds cleanly with `W=1 KCFLAGS=-Werror` at base and after each patch (`logs/W1-*.log`).
- XSA-544 / XSA-546 overlap check: base `c7e6e95444f8` already contains XSA-544 (`d03e35d8317a`, `9a4a429a9682` in `drivers/xen/events/events_base.c` and `drivers/block/xen-blkback/xenbus.c`) and XSA-546 (`eefd1a52182c` in `drivers/net/xen-netback/`). Neither touches `drivers/xen/privcmd.c` (`logs/fixes-and-xsa-check.log`).

## Verbatim before/after results

Reproducer source: [`test_privcmd_pvh.c`](test_privcmd_pvh.c) (`gcc -O2 -Wall -Wextra -Werror -static test_privcmd_pvh.c -o test_privcmd_pvh`).

### 1. `privcmd_ioctl_mmap_resource()` VMA geometry mismatch (`logs/stock-mmap-resource-mismatch.log` vs `logs/patched-all-and-regression.log`)

Unpatched `7.4.0-rc6-gxprivstock` (`test_privcmd_pvh 11331e-mismatch`):

```text
11331e-bad-addr: ioctl rc=-1 errno=3 (No such process)
11331e-bad-addr: UNEXPECTED (expected -1/EINVAL on offset addr)
11331e-mismatch: ioctl(vma=16 pages, num=1) rc=-1 errno=3 (No such process)
[    9.516248] Oops: general protection fault, probably for non-canonical address 0xccccccccccccccdc: 0000 [#1] SMP NOPTI
[    9.516270] CPU: 0 UID: 0 PID: 754 Comm: test_privcmd_pv Not tainted 7.4.0-rc6-gxprivstock #1 PREEMPT(full)
[    9.516292] RIP: 0010:xen_free_unpopulated_pages+0x47/0x80
[    9.516351] RDX: cccccccccccccccc RSI: ffff888005a17248 RDI: 00000000000077ba
[    9.516436] Call Trace:
[    9.516441]  <TASK>
[    9.516445]  privcmd_close+0x6d/0x80 [xen_privcmd]
[    9.516455]  remove_vma+0x24/0x60
```

Unpatched `7.4.0-rc6-gxprivstock` (`test_privcmd_pvh 11331e-rollback`, `logs/stock-mmap-resource-rollback.log`):

```text
11331e-rollback: call1 rc=-1 errno=3 (No such process)
[    9.770920] ------------[ cut here ]------------
[    9.770938] kernel BUG at drivers/xen/privcmd.c:462!
[    9.770952] Oops: invalid opcode: 0000 [#1] SMP NOPTI
[    9.770964] CPU: 0 UID: 0 PID: 727 Comm: test_privcmd_pv Not tainted 7.4.0-rc6-gxprivstock #1 PREEMPT(full)
[    9.770985] RIP: 0010:alloc_empty_pages+0xbe/0xf0 [xen_privcmd]
[    9.771176] Call Trace:
[    9.771182]  <TASK>
[    9.771190]  privcmd_ioctl_mmap_resource.isra.0+0x351/0x420 [xen_privcmd]
[    9.771205]  privcmd_ioctl+0x65/0x210 [xen_privcmd]
```

Patched `7.4.0-rc6-gxprivpatched`:

```text
11331e-bad-addr: ioctl rc=-1 errno=22 (Invalid argument)
11331e-mismatch: ioctl(vma=16 pages, num=1) rc=-1 errno=22 (Invalid argument)
11331e-mismatch: munmap rc=0
test_exit=0
11331e-rollback: call1 rc=-1 errno=3 (No such process)
11331e-rollback: call2 rc=-1 errno=3 (No such process)
11331e-rollback: munmap rc=0
test_exit=0
```

### 2. Whole-VMA `mremap()` on a populated `privcmd` VMA (`logs/stock-mremap-uaf.log` vs `logs/patched-all-and-regression.log`)

Unpatched `7.4.0-rc6-gxprivstock` (`test_privcmd_pvh s3-0003-mremap`):

```text
s3-0003-mremap: mmapbatch_v2 rc=0 errno=0 (Success) errs=[-3,-3]
s3-0003-mremap: BUG: mremap SUCCEEDED (moved=0x79cfa8dc2000, expected MAP_FAILED/EINVAL); unmapping moved VMA...
[    9.937618] Oops: general protection fault, probably for non-canonical address 0x6b6b6b6b6b6b6b7b: 0000 [#1] SMP NOPTI
[    9.937644] CPU: 0 UID: 0 PID: 729 Comm: test_privcmd_pv Not tainted 7.4.0-rc6-gxprivstock #1 PREEMPT(full)
[    9.937662] RIP: 0010:xen_free_unpopulated_pages+0x47/0x80
[    9.937734] RDX: 6b6b6b6b6b6b6b6b RSI: ffff8880129ab998 RDI: 00000000000077bb
[    9.937824] Call Trace:
[    9.937829]  <TASK>
[    9.937835]  privcmd_close+0x6d/0x80 [xen_privcmd]
[    9.937845]  remove_vma+0x24/0x60
```

Patched `7.4.0-rc6-gxprivpatched`:

```text
s3-0003-mremap: mmapbatch_v2 rc=0 errno=0 (Success) errs=[-3,-3]
s3-0003-mremap: mremap rejected as expected: errno=22 (Invalid argument)
s3-0003-mremap: munmap(src) rc=0
test_exit=0
CLEAN: 0 kernel warnings/bugs/oops
```

### 3. Normal-use regression (`logs/patched-all-and-regression.log`)

On the same booted `7.4.0-rc6-gxprivpatched` PVH qube after running all three reproducer modes:

- Boot & kernel log: clean PVH boot, `0` kernel `BUG`/`WARNING`/`Oops`/`Call Trace` lines.
- `qrexec`: bidirectional stdin/stdout `qvm-run` round-trip as `user` and `root` succeeded; `qubes-qrexec-agent` and `qubes-gui-agent` active.
- GUI: `qubes-guid` connected to Xorg `:0` inside the PVH qube and mapped `xfce4-terminal` (`qubes.StartApp+xfce4-terminal`) onto `dom0` `:0` (`window 0x04e00192`, `_QUBES_VMNAME = "e2e-gxpriv-vm"`, `WM_NAME = "Terminal - user@e2e-gxpriv-vm:~"`).
- Cleanup: throwaway qubes and custom VM kernel directories were removed and verified absent (`logs/cleanup-verify-stock.txt`, `logs/cleanup-verify-patched.txt`).

## Untested scope

- A succeeding `XENMEM_acquire_resource` call from a privileged PVH tools domain was not run (`dom0` on Qubes OS 4.3.2 is PV, and an unprivileged PVH guest has no target guest whose resources Xen allows it to acquire); only the VMA geometry checks and the `XENMEM_acquire_resource` error-rollback path ran live.
- The `copy_vma()` `vma_link()` failure and short `move_page_tables()` rollback paths covered by `privcmd_vma_open()` require page-table/VMA allocation failure during `mremap()` and were verified by source inspection rather than fault injection.

## Files

- `test_privcmd_pvh.c`: minimal C reproducer run inside the PVH guest.
- `patches/`: standalone `[RFC PATCH]` diffs against `c7e6e95444f8ce006354c276220cbcf1948d086a`.
- `logs/`: host metadata, verbatim unpatched/patched guest outputs and kernel traces, `W=1 -Werror` build logs, `checkpatch.pl`, `git am` stacking logs, `Fixes:` / XSA-544 / XSA-546 `git show` checks, and cleanup verification logs.
