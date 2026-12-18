# Linux xen/privcmd fixes: `mmap_resource` VMA checks (first version) and `mremap()` rejection

Two robustness fixes for the Linux Xen privcmd driver were tested end to end in a Fedora 44 Xen PVH guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off). On the unpatched kernel, root in the guest crashed the guest kernel through `IOCTL_PRIVCMD_MMAP_RESOURCE` and through a whole-VMA `mremap()`. With both patches the same calls fail without kernel warnings or Oops. Neither bug crosses a domain boundary or has a demonstrated security impact under the Qubes OS threat model.

The `mremap()` fix was mailed as an anonymous `[RFC PATCH] xen/privcmd: forbid relocating privcmd VMAs with mremap()` to the Linux Xen maintainers and lists on 12 December 2026, and the mail links this page. The first `mmap_resource` patch had an incorrect page rollback, so [v2](../linux__xen-privcmd__mmap-resource-v2/README.md), without the rollback, was mailed the same evening instead.

## Result

The first two rows call `IOCTL_PRIVCMD_MMAP_RESOURCE` on a 16-page VMA.

| Case | Unpatched | Patched |
|---|---|---|
| offset `addr` and `num=1`, then `munmap()` | reaches Xen (`ESRCH`), then `munmap()` oopses | fails at once with `-EINVAL` |
| two `num=16` calls on the same VMA | second call after `ESRCH` hits a `kernel BUG` | both fail cleanly with `-ESRCH`, `munmap()` succeeds |
| same-size whole-VMA `mremap()`, then `munmap()` | `mremap()` succeeds, then the moved VMA oopses on `munmap()` | `mremap()` fails with `-EINVAL`, the original VMA stays intact |

Patched runs logged 0 warnings or Oops. The unpatched kernel is `7.4.0-rc6-gxprivstock` (unmodified torvalds/linux `c7e6e95444f8ce006354c276220cbcf1948d086a`). The patched one, `7.4.0-rc6-gxprivpatched`, is the same base and `.config` with the two commits applied. [Kernel traces](#traces) and raw logs (`logs/`).

## What each bug does

`xen/privcmd: validate VMA geometry and roll back pages in privcmd_ioctl_mmap_resource()`: `privcmd_ioctl_mmap_resource()` accepts `kdata.addr != vma->vm_start` or `kdata.num` smaller than `vma_pages(vma)`. It also leaves `vma->vm_private_data` populated when `XENMEM_acquire_resource` fails. `munmap()` then reads past the smaller `pages[]` array, and a second call hits `BUG_ON(vma->vm_private_data != NULL)`. On the unpatched kernel the offset call is followed by `Oops: general protection fault` at `xen_free_unpopulated_pages+0x47/0x80` (`RDX=0xcccccccccccccccc`, the SLUB redzone). The second `num=16` call triggers `kernel BUG at drivers/xen/privcmd.c:462!`.

`xen/privcmd: forbid relocating privcmd VMAs with mremap()`: a same-size whole-VMA `mremap(MREMAP_MAYMOVE | MREMAP_FIXED)` returns early from `check_prep_vma()` (`new_len == old_len`) before the `VM_PFNMAP` check and skips `.may_split`. That duplicates `vma->vm_private_data` into `new_vma`, and closing the old VMA frees `pages[]`. On the unpatched kernel `mremap()` succeeds (`moved=0x79cfa8dc2000`), and `munmap(moved)` then triggers `Oops: general protection fault` at `xen_free_unpopulated_pages+0x47/0x80` (`RDX=0x6b6b6b6b6b6b6b6b`, SLUB `POISON_FREE`).

## Who can trigger each bug

An upstream Linux PVH or HVM domU has the defaults `/dev/xen/privcmd` mode `0600 root:root` and `unrestricted=0`. Without a XenStore `target` node, `privcmd` then restricts open file descriptors to `target_domain = DOMID_IDLE` (`0x7fff`). Root inside the guest reaches both code paths by passing `dom = DOMID_IDLE`. The reproducer also restricts its descriptor to `DOMID_IDLE` explicitly, with `IOCTL_PRIVCMD_RESTRICT`.

The same goes for non-Qubes PVH driver domains, and for a PVH `dom0` that runs a deprivileged user-space device model. A local process there that holds a restricted `privcmd` descriptor for its target guest reaches the same paths for its allowed `domid`. Xen rejects the foreign-domain hypercalls from an unprivileged guest (`-ESRCH`), so the effect stays inside the calling guest's kernel, and `dom0` and sibling domains remain healthy.

On Qubes OS 4.3.2, `dom0` and the device-model stubdomains run as PV domains, where `privcmd_close()` returns immediately without allocating or freeing a `pages[]` array. So neither memory-safety bug affects `dom0` or stubdomains. Inside PVH app qubes, `qubes-linux-utils` sets `/dev/xen/privcmd` to `0660 root:qubes`. That lets `root` or the default `user`, who is in group `qubes` and already has passwordless root in default AppVMs, crash or corrupt only that same qube's kernel. No cross-qube, stubdomain, `dom0`, or hypervisor impact occurs.

## Traces

Reproducer: [`test_privcmd_pvh.c`](test_privcmd_pvh.c), built with `gcc -O2 -Wall -Wextra -Werror -static test_privcmd_pvh.c -o test_privcmd_pvh`.

<details><summary>Unpatched: offset <code>addr</code> and <code>num=1</code> on a 16-page VMA, then <code>munmap()</code> (<code>logs/stock-mmap-resource-mismatch.log</code>)</summary>

`test_privcmd_pvh 11331e-mismatch` on `7.4.0-rc6-gxprivstock`:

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
</details>

<details><summary>Unpatched: two <code>num=16</code> calls on the same VMA (<code>logs/stock-mmap-resource-rollback.log</code>)</summary>

`test_privcmd_pvh 11331e-rollback` on `7.4.0-rc6-gxprivstock`:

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
</details>

<details><summary>Patched: both <code>mmap_resource</code> cases (<code>logs/patched-all-and-regression.log</code>)</summary>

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
</details>

<details><summary>Unpatched: whole-VMA <code>mremap()</code> on a populated VMA (<code>logs/stock-mremap-uaf.log</code>)</summary>

`test_privcmd_pvh s3-0003-mremap` on `7.4.0-rc6-gxprivstock`:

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
</details>

<details><summary>Patched: whole-VMA <code>mremap()</code> (<code>logs/patched-all-and-regression.log</code>)</summary>

```text
s3-0003-mremap: mmapbatch_v2 rc=0 errno=0 (Success) errs=[-3,-3]
s3-0003-mremap: mremap rejected as expected: errno=22 (Invalid argument)
s3-0003-mremap: munmap(src) rc=0
test_exit=0
CLEAN: 0 kernel warnings/bugs/oops
```
</details>

## Normal use on the patched kernel

On the same booted `7.4.0-rc6-gxprivpatched` PVH qube, after all three reproducer modes had run (`logs/patched-all-and-regression.log`):

- Boot and kernel log: a clean PVH boot, with `0` kernel `BUG`/`WARNING`/`Oops`/`Call Trace` lines.
- `qrexec`: a bidirectional stdin/stdout `qvm-run` round trip as `user` and `root` succeeded, and `qubes-qrexec-agent` and `qubes-gui-agent` were active.
- GUI: `qubes-guid` connected to Xorg `:0` inside the PVH qube and mapped `xfce4-terminal` (`qubes.StartApp+xfce4-terminal`) onto `dom0` `:0` as `window 0x04e00192`, with the test qube's name in `_QUBES_VMNAME` and in the window title (`WM_NAME`).
- Cleanup: the throwaway qubes and custom VM kernel directories were removed and verified absent (`logs/cleanup-verify-stock.txt`, `logs/cleanup-verify-patched.txt`).

## Versions and environment

- Stock run: bare-metal Qubes OS 4.3.2 (`boot_id` `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), `xen-hypervisor-4.19.6-7.fc41.x86_64` (Xen `4.19.6`), `dom0` kernel `6.18.66-2.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`, KSM disabled (`/sys/kernel/mm/ksm/run=0`, `pages_shared=0`).
- Patched run and GUI regression: bare-metal Qubes OS 4.3.2 (`boot_id` `2b9452b8-8c8e-474c-81a2-e988c10e27da`), `xen-hypervisor-4.19.6-7.fc41.x86_64` (Xen `4.19.6`), `dom0` kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`, KSM disabled (`/sys/kernel/mm/ksm/run=0`, `pages_shared=0`). The patched non-GUI checks also passed identically on the first bare-metal host.
- Guest kernels: `7.4.0-rc6-gxprivstock` (unmodified `torvalds/linux` `c7e6e95444f8ce006354c276220cbcf1948d086a`) and `7.4.0-rc6-gxprivpatched` (`c7e6e95444f8` + the two `drivers/xen/privcmd.c` commits). Both are built from the same KASAN-free configuration (`CONFIG_XEN_PVH=y`, `CONFIG_XEN_PRIVCMD=m`, `CONFIG_SLUB_DEBUG=y`, `CONFIG_DEBUG_VM=y`, `CONFIG_PAGE_POISONING=y`) and booted with `slub_debug=FZPU loglevel=8`. KASAN is off because `CONFIG_KASAN=y` instruments early x86 Xen PVH boot prior to `kasan_early_init()`. `drivers/xen/privcmd.o` builds cleanly with `W=1 KCFLAGS=-Werror` at base and after each patch (`logs/W1-*.log`).
- XSA-544 / XSA-546 overlap check: base `c7e6e95444f8` already contains XSA-544 (`d03e35d8317a`, `9a4a429a9682` in `drivers/xen/events/events_base.c` and `drivers/block/xen-blkback/xenbus.c`) and XSA-546 (`eefd1a52182c` in `drivers/net/xen-netback/`). Neither touches `drivers/xen/privcmd.c` (`logs/fixes-and-xsa-check.log`).

## Not covered

- A succeeding `XENMEM_acquire_resource` call from a privileged PVH tools domain was not run. `dom0` on Qubes OS 4.3.2 is PV, and an unprivileged PVH guest has no target guest whose resources Xen allows it to acquire. Only the VMA geometry checks and the `XENMEM_acquire_resource` error-rollback path ran live.
- The `copy_vma()` `vma_link()` failure and short `move_page_tables()` rollback paths covered by `privcmd_vma_open()` need a page-table or VMA allocation failure during `mremap()`. They were verified by source inspection rather than fault injection.

## Files

- `test_privcmd_pvh.c`: minimal C reproducer run inside the PVH guest.
- `patches/`: standalone `[RFC PATCH]` diffs against `c7e6e95444f8ce006354c276220cbcf1948d086a`.
- `logs/`: host metadata, the unpatched and patched guest outputs and kernel traces, `W=1 -Werror` build logs, `checkpatch.pl`, `git am` stacking logs, `Fixes:` / XSA-544 / XSA-546 `git show` checks, and cleanup verification logs.

Models used: tests by Gemini 4 Carbon and Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
