# Local Linux `6.18.64` `/dev/xen/*` core driver memory-corruption bugs (`gntalloc`, `gntdev`, `evtchn`, `events_base`, `privcmd`)

> **Verification summary:** Replaced [withdrawn bundle 22](../../patches/WITHDRAWN.md) with four per-driver Kbuild + ASan/UBSan-verified patches (`11331b`–`11331e` in [`patches/verified/linux-kernel/`](../../patches/verified/linux-kernel/README.md)), booted on PV `dom0` `6.18.65-patched` with `/dev/xen/gntdev` `mremap` verified live ([Trace 35](../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt); no default-install privilege escalation claimed because `%qubes` already has `NOPASSWD: ALL`).

Eight unpatched Ring-0 memory-corruption defects in Linux `6.18.63`/`6.18.64` core Xen drivers (seven confirmed live via `objdump` on Qubes OS 4.3.2 `kernel-6.18.64-1.qubes.fc41.x86_64`, where `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}` are `0660 root:qubes`, plus one upstream `CONFIG_XEN_PRIVCMD_EVENTFD` bug).

| | |
|---|---|
| **Finding IDs** | `W2-4-01` through `W2-4-08` |
| **Severity** | **MEDIUM / HIGH upstream** (local `/dev/xen/*` Ring-0 kernel memory safety; on default Qubes `dom0` and default Fedora AppVMs, `/etc/sudoers.d/qubes` already grants `%qubes ALL=(ALL) NOPASSWD: ALL`, so intra-VM user→kernel boundary applies only when `qubes-core-agent-passwordless-root` is removed or in hardened `sys-gui*`/`dom0`) |
| **Why outside the default QSB folder** | Every `/dev/xen/*` trigger (`W2-4-01..05, 07`) requires local `qubes`-group membership inside `dom0` or a VM (no direct cross-VM untrusted guest → `dom0` path, and `%qubes` already has passwordless `sudo` on default Qubes installs); `W2-4-08` requires `CONFIG_XEN_PRIVCMD_EVENTFD` (disabled in live Qubes `6.18.64`). Still important upstream Linux kernel fixes. |
| **Packages / Versions tested** | `kernel-6.18.64-1.qubes.fc41.x86_64` (`CONFIG_XEN_PV_DOM0=y`, `CONFIG_FIND_NORMAL_PAGE=y`, `CONFIG_XEN_GNTDEV_DMABUF=y`, `CONFIG_PANIC_ON_OOPS=y`, `CONFIG_DEBUG_LIST=y`); Linux `6.18.63` source |
| **Proof method** | Line-by-line hostile verification (`v-w2-linux`), live `6.18.64` `objdump` disassembly of `xen-gntalloc.ko`, `xen-gntdev.ko`, `xen-evtchn.ko`, `xen-privcmd.ko`, and 9 ASan/UBSan/TSan pre-fix FAIL → post-fix PASS regression harnesses ([Trace 21](../../traces/21-asan-linux-61864-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.txt)) |
| **Defensive tests** | [`reproducers/fourth-pass/linux-dom0-xen-core/`](../../reproducers/fourth-pass/linux-dom0-xen-core/) |
| **Verified per-driver Linux 6.18.65 replacements** | [`11331b-linux-xen-gntalloc.patch`](../../patches/verified/linux-kernel/11331b-linux-xen-gntalloc.patch), [`11331c-linux-xen-gntdev.patch`](../../patches/verified/linux-kernel/11331c-linux-xen-gntdev.patch), [`11331d-linux-xen-evtchn.patch`](../../patches/verified/linux-kernel/11331d-linux-xen-evtchn.patch), & [`11331e-linux-xen-privcmd.patch`](../../patches/verified/linux-kernel/11331e-linux-xen-privcmd.patch) (Kbuild `-Werror` + real-source ASan/UBSan `PRE FAIL -> POST PASS` + hostile review PASS: [index & logs](../../patches/verified/linux-kernel/README.md); replaces [WITHDRAWN patch 22](../../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch), [WITHDRAWN.md](../../patches/WITHDRAWN.md)). |
| **Master ledger** | [`09-fourth-pass-memory-corruption-ledger.md`](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) |

## Plain-English summary of all 8 bugs

1. **`W2-4-01` — `drivers/xen/gntalloc.c:469-556` (`gntalloc_vma_close` / `gntalloc_mmap`, live `xen-gntalloc.ko`):** `gntalloc_mmap()` walks per-file `next_file` (offset 16), while `gntalloc_vma_close()` walks the **global** `next_gref` list (offset 0). Interleaving allocations across two file descriptors (`fdA` → `fdB` → `fdA`) and unmapping `fdA` deterministically frees `fdB`'s live `gref` while still linked on `privB->list` → Ring-0 `kmalloc-96` UAF, double-free, and global `gref_list` corruption.
2. **`W2-4-02` — `drivers/xen/gntdev.c:529-541, 1094-1122` (`gntdev_vma_find_normal_page`, live PV `dom0` with `CONFIG_FIND_NORMAL_PAGE=y`):** `gntdev_vmops` lacks `.mremap`; `mremap(old, len, len, MREMAP_FIXED, new)` moves a pinned `_PAGE_SPECIAL` self-grant PTE while `map->pages_vm_start` stays stale. Subsequent `vm_normal_page()` indexes `map->pages[(new_addr - old_addr) >> 12]` with no bounds check → arbitrary-offset Ring-0 heap OOB read and fake `struct page *` dereference. *(Hostile verifier `v-w2-linux` verified every step end-to-end across Linux 6.18 and Xen 4.19; PV dom0 local only.)*
3. **`W2-4-03` — `drivers/xen/gntdev.c:449-505, 794-808` (live `xen-gntdev.ko`):** Reusing a single embedded `map->unmap_data` across hole-split ranges or concurrent `MADV_DONTNEED` overwrites an in-flight `delayed_work` / timer-wheel object; unlocked RMW `notify.flags &= ~UNMAP_NOTIFY_CLEAR_BYTE` races `gntdev_ioctl_notify()` causing double `evtchn_put()` UAF.
4. **`W2-4-04` — `drivers/xen/gntdev-dmabuf.c:444-474, 644-646, 788-804` (live `CONFIG_XEN_GNTDEV_DMABUF=y`):** `gntdev_ioctl_dmabuf_imp_to_refs()` links onto `priv->imp_list` and unlocks before `copy_to_user()`, racing `IMP_RELEASE` → heap UAF read leaking up to 256 KiB of kernel heap to userspace; `dmabuf_exp_from_refs()` publishes `map` onto `priv->maps` before mapping → export map UAF/double-free.
5. **`W2-4-05` — `drivers/xen/events/events_base.c:1186-1231, 1439-1450, 1578-1591` + `drivers/xen/evtchn.c:405-412, 545-560` (live `xen-evtchn.ko`):** Calling `IOCTL_EVTCHN_BIND_STATIC` on any live non-shared kernel port (`refcnt == -1`) fails `request_irq(-EBUSY)` and calls `unbind_from_irq()`, prematurely closing the live kernel event channel and freeing `irq_info` + `irq_desc` (UAF). A second fd binding an already-bound user port clobbers `refcnt` `2 → 1` via `evtchn_make_refcounted()`.
6. **`W2-4-06` — `drivers/xen/events/events_base.c` (built into `dom0` `vmlinux`):** RCU-less `info_for_irq()` / `evtchn_to_info()` dereferences across `evtchn_from_irq` (`notify_remote_via_irq`), `irq_from_evtchn`, `cpu_from_evtchn`, `xen_clear_irq_pending`, and `xen_test_irq_shared`, plus `lateeoi_list_add()` vs `delayed_free_irq()` UAF.
7. **`W2-4-07` — `drivers/xen/privcmd.c:462, 783-856, 1592-1609` (live `xen-privcmd.ko`):** `privcmd_ioctl_mmap_resource()` omits `vma->vm_private_data == NULL`, `kdata.addr == vma->vm_start`, and `num << PAGE_SHIFT == vma_size` checks, and does not roll back `alloc_empty_pages()` on error — triggering deterministic `privcmd_close()` OOB read + `BUG_ON` even on `-EPERM` and restricted fds in PVH/HVM VMs, and cross-VMA foreign PTE overwrite in PV dom0. *(Note: hostile verifier corrected that `kdata.num` is 64-bit `__u64`, not 32-bit.)*
8. **`W2-4-08` — `drivers/xen/privcmd.c:904-965` (upstream Linux `CONFIG_XEN_PRIVCMD_EVENTFD`, disabled in Qubes `6.18.64`):** `irqfd_wakeup()` on `EPOLLHUP` calls `irqfd_deactivate()` without `if (!list_empty(&kirqfd->list))`, causing heap UAF + double-free of `struct privcmd_kernel_irqfd`.

## Am I affected?

Run in **dom0** (or any Qubes VM):

```bash
uname -r
ls -l /dev/xen/{gntalloc,gntdev,evtchn,privcmd}
getent group qubes
```

## Immediate Workaround & Fix

- **Immediate workaround:** Ensure no untrusted accounts belong to group `qubes` in `dom0` or `sys-gui*`, and avoid running untrusted processes as a `qubes`-group user.
- **Verified per-driver kernel fixes (`11331b`–`11331e`):** [Combined patch 22 remains WITHDRAWN — DO NOT APPLY](../../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch); use the four standalone Kbuild `-Werror` + ASan/UBSan-verified patches [`11331b-linux-xen-gntalloc.patch`](../../patches/verified/linux-kernel/11331b-linux-xen-gntalloc.patch), [`11331c-linux-xen-gntdev.patch`](../../patches/verified/linux-kernel/11331c-linux-xen-gntdev.patch), [`11331d-linux-xen-evtchn.patch`](../../patches/verified/linux-kernel/11331d-linux-xen-evtchn.patch), and [`11331e-linux-xen-privcmd.patch`](../../patches/verified/linux-kernel/11331e-linux-xen-privcmd.patch) (booted on PV `dom0` `6.18.65-patched` with live `/dev/xen/gntdev` `mremap` verification in [Trace 35](../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt)).
