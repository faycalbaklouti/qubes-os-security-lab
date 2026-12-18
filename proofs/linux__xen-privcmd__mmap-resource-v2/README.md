# Linux xen/privcmd: validate the VMA in `privcmd_ioctl_mmap_resource()` (v2)

`IOCTL_PRIVCMD_MMAP_RESOURCE` accepts a privcmd VMA that is already populated, starts somewhere else, or is bigger than the request. In a PVH or HVM guest, root can use that to make `munmap()` read past the end of the driver's `pages[]` array, which causes a general protection fault. A second call on the same VMA hits `BUG_ON()`. The fix returns `-EINVAL` for those requests. It's a 3-line change to one condition.

On bare-metal Qubes OS 4.3.2, the unpatched module oopsed or hit the `BUG_ON()` in both cases. The patched module returned `EINVAL`, `munmap()` returned 0, and the kernel log stayed clean. The patch was mailed as an anonymous `[RFC PATCH] xen/privcmd: validate the VMA in privcmd_ioctl_mmap_resource()` to the Linux Xen maintainers and lists on 12 December 2026, and the mail links this page.

## Result

Same guest kernel, same boot options. The only difference is which `xen-privcmd.ko` the qube loads at boot.

| Case | Unpatched module | Patched module |
|---|---|---|
| 16-page VMA, `num = 1` (and `addr = vma + 4K`), then `munmap()` | reaches Xen (`ESRCH`), then `munmap()` oopses | both calls return `EINVAL`, `munmap()` returns 0 |
| 16-page VMA, `num = 16` twice (Xen fails the first call), then `munmap()` | call 1 `ESRCH`, call 2 hits a `kernel BUG` | call 1 `ESRCH`, call 2 `EINVAL`, `munmap()` returns 0 |
| Well-formed requests and size query | `ESRCH` from Xen, `munmap()` 0 | identical |
| Plain hypercall on an unrestricted fd | returns Xen 4.19 | identical |
| Kernel log during the test window | Oops / BUG as above | no `BUG`, `WARNING`, `Oops`, `Call Trace` or SLUB report |

The kernel ran with `slub_debug=FZPU`. The oops in the first row is `Oops: general protection fault ... 0xccccccccccccccdc` at `xen_free_unpopulated_pages+0x47` via `privcmd_close+0x6d` (SLUB redzone). The `BUG` in the second row is `kernel BUG at privcmd.c:462!`, in `alloc_empty_pages()`. The well-formed requests had `addr` = VMA start and `num` = VMA pages (1/4/16 pages). The plain hypercall was `xen_version`.

<details><summary>Patched module: both cases and the well-formed requests (<code>logs/patched-11331e-mismatch+11331e-rollback+regress.log</code>)</summary>

```text
LOADED MODULE = patched build (build-id 52913be16c824a314496207d882a76c4ce57af75)
=== EXEC /etc/gxpriv/test_privcmd_pvh 11331e-mismatch
11331e-bad-addr: ioctl rc=-1 errno=22 (Invalid argument)
11331e-mismatch: ioctl(vma=16 pages, num=1) rc=-1 errno=22 (Invalid argument)
11331e-mismatch: munmap rc=0
test_exit=0
=== EXEC /etc/gxpriv/test_privcmd_pvh 11331e-rollback
11331e-rollback: call1 rc=-1 errno=3 (No such process)
11331e-rollback: call2 rc=-1 errno=22 (Invalid argument)
11331e-rollback: munmap rc=0
test_exit=0
=== EXEC /etc/gxpriv/test_privcmd_pvh regress
regress: well-formed mmap_resource(vma=1 pages, num=1) rc=-1 errno=3 (No such process), munmap rc=0
regress: well-formed mmap_resource(vma=4 pages, num=4) rc=-1 errno=3 (No such process), munmap rc=0
regress: well-formed mmap_resource(vma=16 pages, num=16) rc=-1 errno=3 (No such process), munmap rc=0
regress: size query (addr=0, num=0) rc=-1 errno=3 (No such process)
regress: unrestricted fd IOCTL_PRIVCMD_HYPERCALL(xen_version) = 262163 -> Xen 4.19
test_exit=0
=== DMESG CHECK (test window)
bug/warn/oops/slub lines: 0
```
</details>

<details><summary>Unpatched module: num = 1 on a 16-page VMA, then munmap() (guest console, <code>logs/stock-11331e-mismatch.console.log</code>)</summary>

The guest kernel hung after this oops, so qrexec stopped answering. The trace comes from the guest's console log in dom0.

```text
LOADED MODULE = stock build (build-id 8827ba26cebc8c1ec40394bb027b0ead21aaa16e)
11331e-bad-addr: ioctl rc=-1 errno=3 (No such process)
11331e-bad-addr: UNEXPECTED (expected -1/EINVAL on offset addr)
11331e-mismatch: ioctl(vma=16 pages, num=1) rc=-1 errno=3 (No such process)
[    7.162938] Oops: general protection fault, probably for non-canonical address 0xccccccccccccccdc: 0000 [#1] SMP NOPTI
[    7.162961] CPU: 0 UID: 0 PID: 855 Comm: test_privcmd_pv Tainted: G           O        7.4.0-rc6-gxnkstock #1 PREEMPT(full)
[    7.162985] RIP: 0010:xen_free_unpopulated_pages+0x47/0x80
[    7.163045] RDX: cccccccccccccccc RSI: ffff88800a16d948 RDI: 00000000000077db
[    7.163136] Call Trace:
[    7.163145]  privcmd_close+0x6d/0x80 [xen_privcmd]
[    7.163155]  remove_vma+0x24/0x60
```
</details>

<details><summary>Unpatched module: two num = 16 calls on the same VMA (<code>logs/stock-11331e-rollback.log</code>)</summary>

```text
LOADED MODULE = stock build (build-id 8827ba26cebc8c1ec40394bb027b0ead21aaa16e)
11331e-rollback: call1 rc=-1 errno=3 (No such process)
[    7.403696] kernel BUG at privcmd.c:462!
[    7.403704] Oops: invalid opcode: 0000 [#1] SMP NOPTI
[    7.403714] CPU: 1 UID: 0 PID: 853 Comm: test_privcmd_pv Tainted: G           O        7.4.0-rc6-gxnkstock #1 PREEMPT(full)
[    7.403737] RIP: 0010:alloc_empty_pages+0xbe/0xf0 [xen_privcmd]
[    7.403884] Call Trace:
[    7.403894]  privcmd_ioctl_mmap_resource.isra.0+0x351/0x420 [xen_privcmd]
[    7.403906]  privcmd_ioctl+0x65/0x210 [xen_privcmd]
```
</details>

## Changes from the first version

This record replaces the `mmap_resource` part of the earlier record, [`linux__xen-privcmd__e2e-2026-12-12`](../linux__xen-privcmd__e2e-2026-12-12/README.md). That version also freed the pages when `XENMEM_acquire_resource` failed. This was wrong: Xen can fail after mapping part of the range for a translated caller, and the stock code leaves those pages attached so that `privcmd_close()` unmaps them before freeing them.

v2 drops that hunk. The new check on `vma->vm_private_data` is enough to turn the second-call `BUG_ON()` into `-EINVAL`, and `munmap()` then releases the array through `privcmd_close()` as before. v2 also drops the `xen_remap_vma_range()` length change, which doesn't change anything on x86 once the size check is in place.

## Normal use on the patched module

The qube loads the module under test at boot, so all of its privcmd users run on it: `qubesdb-daemon`, `qrexec-agent`, `qubes-gui` and `xl devd` each held open privcmd fds during the run. With the patched module the qube booted with no `BUG`, `WARNING`, `Oops` or SLUB lines. `qvm-run` worked as `user` and `root` (stdin/stdout round trip), and `qubesdb-read /name` returned the qube name. `qubes-db`, `qubes-qrexec-agent`, `qubes-gui-agent` and `xendriverdomain` were all active.

The GUI agent ran, but no window was shown on dom0's screen in this run. The earlier record checked that on a guest kernel with the v1 patch built in.

## Who can reach it

This needs root (or a process holding a privcmd fd) in a Linux PVH or HVM guest. PV domains aren't affected, because `privcmd_close()` returns early there. That includes Qubes OS dom0 and its device-model stubdomains. Xen rejects the foreign-domain hypercall from an unprivileged guest (`ESRCH`), so the crash or memory corruption stays inside the calling guest's own kernel.

The run used a fd restricted to `DOMID_IDLE` with `IOCTL_PRIVCMD_RESTRICT`. That is the state a domU fd starts in when `unrestricted` is off, and also the state under kernel lockdown, where the `unrestricted` parameter is ignored. The test kernel itself was booted with `xen_privcmd.unrestricted`, and the module was loaded with `unrestricted=1`. This is the same class as XSA-487 (root in a PVH/HVM guest corrupting kernel memory through privcmd, which matters under lockdown). Lockdown itself wasn't enabled in this test.

## Environment

- Host: bare-metal Qubes OS 4.3.2, `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, KSM off in dom0 (`ksm_run=0`, `pages_shared=0`).
- Guest: Fedora 44 StandaloneVM cloned from `fedora-44-xfce`, PVH, 1000 MB, no network.
- Guest kernel: `7.4.0-rc6-gxnkstock`, built from `torvalds/linux` `c7e6e95444f8` with a KASAN-free debug config (`CONFIG_SLUB_DEBUG`, `CONFIG_DEBUG_VM`) and `CONFIG_XEN_PRIVCMD=m`.
- Boot options: `xen_privcmd.unrestricted slub_debug=FZPU loglevel=8`. `kernel.panic_on_oops=0` was set before the tests.
- Modules: `xen-privcmd.ko` was built out of tree against the build tree of that kernel, from `drivers/xen/privcmd{,-buf}.c` at `c7e6e95444f8`, without and with the patch, with `W=1 KCFLAGS=-Werror`, and signed with the kernel's build key (`logs/module-build.log`). The qube loads it at boot through `/etc/modprobe.d` (`install xen_privcmd /usr/sbin/insmod /etc/gxpriv/xen-privcmd.ko unrestricted=1`). Every run checks the loaded module's GNU build-id (stock `8827ba26...`, patched `52913be1...`). The taint `O` (out-of-tree) in the traces comes from this.
- Patch checks: `git am` applies cleanly on `torvalds/linux` master `c7e6e95444f8`, `xen/tip` `for-linus-7.5` `292ac9b693fa` and `xen/tip` `linux-next` `1c440400250c` (`logs/git-am.log`). `checkpatch.pl --strict` reports only the missing `Signed-off-by:` and an unknown `Fixes:` id caused by the shallow clone (`logs/checkpatch.log`). The id is verified in `logs/fixes-and-xsa-check.log`.

Commands (dom0): `run.sh patched 11331e-mismatch 11331e-rollback regress`, then `run.sh stock <mode>` once per mode, each in a fresh boot. Reproducer: [`test_privcmd_pvh.c`](test_privcmd_pvh.c) (`gcc -O2 -Wall -Wextra -Werror -static`).

## Not covered

- A successful `XENMEM_acquire_resource` mapping on a PVH or HVM tools domain. An unprivileged PVH guest has no target domain whose resources Xen lets it acquire, and Qubes dom0 is PV. The new condition does apply to PV callers too. libxenforeignmemory (`tools/libs/foreignmemory/linux.c`) maps `nr_frames` Xen pages with a fresh `mmap()` and passes that address and count, so it already passes the check. That was checked by reading the code, not by running it.
- The partial-failure path that v1 got wrong (Xen mapping some frames and then failing). v2 leaves that path exactly as it is upstream.
- `logs/extra-*` is a first patched run that also ran the separate `mremap()` reproducer by mistake. That bug isn't fixed by this patch (it's the other privcmd patch), and the guest crashed there as expected. It's kept for completeness and isn't part of the result above.
- The throwaway qube and the copied guest kernel directory were removed afterwards (`logs/cleanup-verify.txt`).

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
