# <a name="local-linux-61864-devxen-core-driver-memory-corruption-bugs-gntalloc-gntdev-evtchn-events_base-privcmd"></a>Eight memory-corruption bugs in the Linux Xen device drivers behind `/dev/xen/*`, reachable only from inside one domain

The Linux 6.18 kernel drivers behind the Xen device files have eight memory-corruption bugs: use-after-free, double free and out-of-bounds reads in kernel memory. A process with access to `/dev/xen/*` can trigger them only in its own domain, dom0 or a qube. On Qubes OS only members of group `qubes` may open them, so keep untrusted accounts out of that group.

These bugs are not security vulnerabilities under the Qubes threat model, because every trigger needs local access to `/dev/xen/*` as a member of group `qubes`, in dom0 or in a qube. In dom0 and default Fedora app qubes, that group already has passwordless root: `/etc/sudoers.d/qubes` grants `%qubes ALL=(ALL) NOPASSWD: ALL`. So this is dom0, or root in a qube, attacking itself. No path from one qube into dom0 or another qube was shown. The eighth bug needs `CONFIG_XEN_PRIVCMD_EVENTFD`, which the Qubes kernel leaves disabled.

They are still worth fixing in upstream Linux: they corrupt kernel memory. Inside a qube the user-to-kernel boundary matters where `qubes-core-agent-passwordless-root` is removed, and in a hardened `sys-gui*` or dom0.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW on this tracker's scale, memory-safety hygiene in Qubes.  |
| Threat model | Outside: local `qubes`-group access to `/dev/xen/*` in the same domain |
| Shown by | `objdump` of the live kernel, 9 sanitizer regression harnesses, and a boot of the patched kernel as a PV dom0 |
| Upstream | The evtchn and privcmd fixes went to the Linux Xen maintainers on 11 and 12 December 2026, with no reply on the lists. The gntalloc and gntdev fixes were not sent. |
| Fix | Four per-driver patches in this repository |
| Workaround | Keep untrusted accounts out of group `qubes` |

## <a name="plain-english-summary-of-all-8-bugs"></a>The eight bugs

All eight are in Linux `6.18.63` and `6.18.64`. Seven were confirmed live with `objdump` on the Qubes OS 4.3.2 kernel `kernel-6.18.64-1.qubes.fc41.x86_64`. That disassembly shows the vulnerable code is present in the live kernel. The failures themselves were reproduced in sanitizer harnesses, and only the gntdev `mremap` fix was checked on a running kernel. The eighth is an upstream bug in code that Qubes builds without.

### 1. gntalloc frees a grant that another open file still uses

`gntalloc` walks different lists when allocating and closing grants. Allocating grants on two open files in turn, then unmapping the first, frees a grant that the second file still has linked. The result is a kernel use-after-free, a double free and a corrupted global grant list.

### 2. gntdev mappings can be moved with `mremap()`

The gntdev mapping has no `mremap` handler. After `mremap()` moves a mapping, its recorded start address is stale, and a later page lookup indexes an array with no bounds check. That is an out-of-bounds read of kernel heap at an arbitrary offset, and a dereference of a fake `struct page *`.  This affects only a local PV dom0.

### 3. gntdev reuses one unmap record and races its notify flag

One embedded unmap record is reused across split ranges or concurrent `MADV_DONTNEED` calls, which overwrites a pending delayed-work or timer object. An unlocked update of the notify flag races the notify ioctl and leads to a double `evtchn_put()`, a use-after-free.

### 4. gntdev dma-buf import and export race their release

The import ioctl publishes its entry and unlocks before it copies the result to user space, so a racing release makes it read freed heap. That can leak up to 256 KiB of kernel heap to user space. The export path publishes a map before mapping it, which leads to a use-after-free or double free.

### 5. Binding a live kernel event channel frees it

`IOCTL_EVTCHN_BIND_STATIC` on a live event channel that the kernel uses alone fails, and its error path closes that channel and frees its IRQ structures, a use-after-free. A second open file that binds an already bound user port drops its reference count from 2 to 1.

### 6. Event-channel lookups in the kernel core run without RCU

Several lookups between event channels and IRQs dereference their structures without RCU protection. The late-EOI list also races the delayed free of an IRQ, a use-after-free. This code is built into the dom0 kernel.

### 7. privcmd maps a resource without checking the VMA

`privcmd_ioctl_mmap_resource()` doesn't check the VMA it maps into, and doesn't roll back its page allocation on error. That gives a deterministic out-of-bounds read and `BUG_ON` when the file is closed, even after `-EPERM` and on restricted file descriptors in PVH and HVM qubes. In a PV dom0 it can also overwrite a foreign page-table entry of another VMA.

### 8. privcmd frees an irqfd twice on hang-up

With `CONFIG_XEN_PRIVCMD_EVENTFD`, a hang-up event deactivates an irqfd without checking that it is still on its list: a heap use-after-free and double free of `struct privcmd_kernel_irqfd`. Qubes builds `6.18.64` without this option.

<details>
<summary>Files, lines and mechanisms of the eight bugs</summary>

Bug 1 is in `drivers/xen/gntalloc.c:469-556` (`gntalloc_vma_close` / `gntalloc_mmap`, live `xen-gntalloc.ko`). `gntalloc_mmap()` walks the per-file `next_file` (offset 16), while `gntalloc_vma_close()` walks the **global** `next_gref` list (offset 0). Interleaving allocations across two file descriptors (`fdA`, then `fdB`, then `fdA`) and unmapping `fdA` frees `fdB`'s live `gref` while it is still linked on `privB->list`. The result is a Ring-0 `kmalloc-96` use-after-free, a double free and corruption of the global `gref_list`.

Bug 2 is in `drivers/xen/gntdev.c:529-541, 1094-1122` (`gntdev_vma_find_normal_page`, live PV dom0 with `CONFIG_FIND_NORMAL_PAGE=y`). `gntdev_vmops` lacks `.mremap`. `mremap(old, len, len, MREMAP_FIXED, new)` moves a pinned `_PAGE_SPECIAL` self-grant PTE while `map->pages_vm_start` stays stale. A later `vm_normal_page()` indexes `map->pages[(new_addr - old_addr) >> 12]` with no bounds check, a Ring-0 heap read out of bounds at an arbitrary offset and a fake `struct page *` dereference. The hostile verifier `v-w2-linux` verified every step end to end across Linux 6.18 and Xen 4.19.

Bug 3 is in `drivers/xen/gntdev.c:449-505, 794-808` (live `xen-gntdev.ko`). Reusing a single embedded `map->unmap_data` across hole-split ranges or concurrent `MADV_DONTNEED` overwrites an in-flight `delayed_work` or timer-wheel object. The unlocked read-modify-write `notify.flags &= ~UNMAP_NOTIFY_CLEAR_BYTE` races `gntdev_ioctl_notify()`, causing a double `evtchn_put()` use-after-free.

Bug 4 is in `drivers/xen/gntdev-dmabuf.c:444-474, 644-646, 788-804` (live `CONFIG_XEN_GNTDEV_DMABUF=y`). `gntdev_ioctl_dmabuf_imp_to_refs()` links onto `priv->imp_list` and unlocks before `copy_to_user()`, racing `IMP_RELEASE`: a heap use-after-free read that leaks up to 256 KiB of kernel heap to user space. `dmabuf_exp_from_refs()` publishes `map` onto `priv->maps` before mapping it, an export-map use-after-free or double free.

Bug 5 is in `drivers/xen/events/events_base.c:1186-1231, 1439-1450, 1578-1591` and `drivers/xen/evtchn.c:405-412, 545-560` (live `xen-evtchn.ko`). Calling `IOCTL_EVTCHN_BIND_STATIC` on any live non-shared kernel port (`refcnt == -1`) fails `request_irq(-EBUSY)` and calls `unbind_from_irq()`. That closes the live kernel event channel early and frees `irq_info` and `irq_desc` (use-after-free). A second file descriptor that binds an already bound user port clobbers `refcnt` from `2` to `1` through `evtchn_make_refcounted()`.

Bug 6 is in `drivers/xen/events/events_base.c`, built into the dom0 `vmlinux`. RCU-less `info_for_irq()` / `evtchn_to_info()` dereferences happen across `evtchn_from_irq` (`notify_remote_via_irq`), `irq_from_evtchn`, `cpu_from_evtchn`, `xen_clear_irq_pending` and `xen_test_irq_shared`, plus a `lateeoi_list_add()` versus `delayed_free_irq()` use-after-free.

Bug 7 is in `drivers/xen/privcmd.c:462, 783-856, 1592-1609` (live `xen-privcmd.ko`). `privcmd_ioctl_mmap_resource()` omits the checks `vma->vm_private_data == NULL`, `kdata.addr == vma->vm_start` and `num << PAGE_SHIFT == vma_size`, and doesn't roll back `alloc_empty_pages()` on error. That triggers a deterministic `privcmd_close()` out-of-bounds read and `BUG_ON`, even on `-EPERM` and restricted file descriptors in PVH/HVM VMs, and a cross-VMA foreign PTE overwrite in a PV dom0. The hostile verifier corrected that `kdata.num` is a 64-bit `__u64`, not 32-bit.

Bug 8 is in `drivers/xen/privcmd.c:904-965` (upstream Linux `CONFIG_XEN_PRIVCMD_EVENTFD`, disabled in Qubes `6.18.64`). `irqfd_wakeup()` on `EPOLLHUP` calls `irqfd_deactivate()` without `if (!list_empty(&kirqfd->list))`, causing a heap use-after-free and double free of `struct privcmd_kernel_irqfd`.

</details>

## Am I affected?

Run this in dom0 or in any qube:

```bash
uname -r
ls -l /dev/xen/{gntalloc,gntdev,evtchn,privcmd}
getent group qubes
```

On Qubes OS 4.3.2 the device files are `0660 root:qubes`. The bugs matter only where a member of group `qubes` isn't fully trusted.

## <a name="immediate-workaround--fix"></a>Workaround

Keep untrusted accounts out of `qubes` in dom0 and `sys-gui*`. Don't run untrusted processes as a group member.

## Fix and how it was tested

Use the four standalone per-driver patches for Linux 6.18.65: [`11331b-linux-xen-gntalloc.patch`](../../patches/verified/linux-kernel/11331b-linux-xen-gntalloc.patch), [`11331c-linux-xen-gntdev.patch`](../../patches/verified/linux-kernel/11331c-linux-xen-gntdev.patch), [`11331d-linux-xen-evtchn.patch`](../../patches/verified/linux-kernel/11331d-linux-xen-evtchn.patch) and [`11331e-linux-xen-privcmd.patch`](../../patches/verified/linux-kernel/11331e-linux-xen-privcmd.patch). Each builds with Kbuild `-Werror` and passed hostile review and a real-source ASan/UBSan test (`PRE FAIL -> POST PASS`) ([index and logs](../../patches/verified/linux-kernel/README.md)).

They replace the combined [patch 22, which remains WITHDRAWN: do not apply it](../../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch) ([WITHDRAWN.md](../../patches/WITHDRAWN.md)).

`6.18.65-patched` booted as a PV dom0 kernel, and the `/dev/xen/gntdev` `mremap` fix was checked live ([Trace 35](../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt)).

Verification included line-by-line review, live `objdump` disassembly of the four driver modules on `6.18.64`, and 9 ASan/UBSan/TSan regression harnesses that fail before the fixes and pass afterward ([Trace 21](../../traces/21-asan-linux-61864-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.txt)). The defensive tests are in [`reproducers/fourth-pass/linux-dom0-xen-core/`](../../reproducers/fourth-pass/linux-dom0-xen-core/).

The tested package was `kernel-6.18.64-1.qubes.fc41.x86_64`, with `CONFIG_XEN_PV_DOM0=y`, `CONFIG_FIND_NORMAL_PAGE=y`, `CONFIG_XEN_GNTDEV_DMABUF=y`, `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_DEBUG_LIST=y`, together with the Linux `6.18.63` source.

See also [Advisory 39](39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md) (`S3b-03`–`S3b-06`) and [Advisory 48](48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md), whose `P2-06` fixes a `gntdev` `copy_to_user` deadlock and is rebased on `11331c`.

## Upstream

Status on 17 December 2026, from the [submission manifest](../../docs/audit-completion-and-submission-manifest-2026-12-11.md) and the [upstream status page](../UPSTREAM-STATUS.md):

| Patch | State |
|---|---|
| `11331b`, gntalloc | Not sent: the trigger stays in one domain |
| `11331c`, gntdev | Not sent, for the same reason |
| `11331d`, evtchn | The `BIND_STATIC` hardening went to Juergen Gross and Stefano Stabellini on 11 December 2026, as a two-patch RFC with a new status ioctl |
| `11331e`, privcmd | Sent on 12 December 2026 as an [RFC][rfc-mmap], with the Xen security team in Cc. No reply on the lists, and no privcmd commit in Linux mainline since. |

The new ioctl of the evtchn RFC is `IOCTL_EVTCHN_STATUS`, and the privcmd RFC is titled `xen/privcmd: validate the VMA in privcmd_ioctl_mmap_resource()`.

A related fix, `xen/privcmd: forbid relocating privcmd VMAs with mremap()`, went to the same recipients on 12 December 2026 ([RFC][rfc-mremap]). The Xen security team answered it privately on 13 December, and there is no reply on the lists and no fix in Linux mainline. The upstream status page lists both privcmd reports with the note "Qubes OS not affected". Bug 7 is in the Qubes kernel, but only local `qubes`-group access reaches it.

These bugs first went upstream in the bundled issue [QubesOS/qubes-issues#11331][i11331]. A maintainer asked for separate issues, so on 3 December 2026 it was narrowed to a `qrexec-daemon` bug, and on 12 December its policy-handler part moved to [#11399][i11399]. Pull request [QubesOS/qubes-core-qrexec#256][pr256] fixes those two `qrexec-daemon` bugs, not the kernel bugs on this page.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check tested whether these bugs or the related `qrexec-daemon` bug could give an attacker control of the instruction pointer (`RIP`).   No tested case gave control, before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results, proof files and rerun command</summary>

The proof index classifies `qrexec-daemon` as A1 and `/dev/xen/*` as B (`0660 root:qubes`, local only).

`elf_cfg_check.py` found `0` dynamic indirect calls across all `4,919` `.text` instructions of `qrexec-daemon`, with `0` non-CRT dynamic indirect jumps. Only the 2 glibc CRT startup stubs `register_tm_clones`/`deregister_tm_clones` use `jmp *%rax`. `struct _policy_pending` has `0` pointers, and `i == 256` only reads the adjacent `.bss` `clients[0].version` into `qrexec_log`.

It also found `0` indirect calls across `xen-gntalloc.ko` (`24` functions), `xen-gntdev.ko` (`98`), `xen-privcmd.ko` (`58`), `xen-scsiback.ko` (`92` functions, unloaded by default) and `xen_pcibk_disconnect`.

The mechanism suites ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`) confirm PIE, Full RELRO and NX, an async-signal-safe `sigchld_handler`, and `0` `LD_PRELOAD`/`BASH_ENV` environment fields in `qrexec.h`. After the fixes (`11331a..g`, `11327b`, `m2-04`, `libxl-qmp-01`), `12/12` subtests exit `0` with `PC_CONTROLLED = 0`.

The proof is [`lane-08-11331-dom0-xen-devs-qrexec.md`](../../verification/pc-control-proofs/proofs/lane-08-11331-dom0-xen-devs-qrexec.md), with its JSON verdict [`lane-08-11331-dom0-xen-devs-qrexec.json`](../../verification/pc-control-proofs/verdicts/lane-08-11331-dom0-xen-devs-qrexec.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-08-11331-dom0-xen-devs-qrexec/tests/run_test.py
```

</details>

## Corrections to this page

On 12 December 2026 the file was renamed from `28-HIGH-LOCAL` to `28-LOW-LOCAL` to match the evidence.

On 12 December 2026 the upstream note was corrected: `#11331` was split as a maintainer asked, and its policy-handler part became `#11399`.

The 18 December 2026 correction removed the implication that `qubes-core-qrexec#256` fixed these kernel bugs.

## Review records

<details>
<summary>Finding IDs and review</summary>

The [master ledger of the fourth pass](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) lists all eight finding IDs. The hostile verifier was `v-w2-linux`.

</details>

[rfc-mmap]: https://lore.kernel.org/all/179710958040.3731173.1329525945302665159@proton.me/
[rfc-mremap]: https://lore.kernel.org/all/179710951130.3730541.16511326580612760178@proton.me/
[i11331]: https://github.com/QubesOS/qubes-issues/issues/11331
[i11399]: https://github.com/QubesOS/qubes-issues/issues/11399
[pr256]: https://github.com/QubesOS/qubes-core-qrexec/pull/256

Models used: finding and verification by Gemini 4 Neon, patches by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5, text review by GPT 6.3 Astra and Gemini 4 Neon.