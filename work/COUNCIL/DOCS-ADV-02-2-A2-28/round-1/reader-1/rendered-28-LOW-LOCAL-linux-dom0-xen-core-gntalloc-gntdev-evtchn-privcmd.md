# <a name="local-linux-61864-devxen-core-driver-memory-corruption-bugs-gntalloc-gntdev-evtchn-events_base-privcmd"></a>Eight memory-corruption bugs in the Linux Xen device drivers behind `/dev/xen/*`, reachable only from inside one domain

The bugs in Linux 6.18 cause use-after-free, double free and out-of-bounds reads in kernel memory. A process with access to `/dev/xen/*` can trigger them only in its own domain, dom0 or a qube. On Qubes OS only members of group `qubes` may open them, so keep untrusted accounts out of that group.

These bugs fall outside the Qubes threat model because every trigger requires local `qubes`-group access to `/dev/xen/*`. In dom0 and default Fedora app qubes, that group already has passwordless root: `/etc/sudoers.d/qubes` grants `%qubes ALL=(ALL) NOPASSWD: ALL`. So this is dom0, or root in a qube, attacking itself. No path from one qube into dom0 or another qube was shown. The eighth bug needs `CONFIG_XEN_PRIVCMD_EVENTFD`, which the Qubes kernel leaves disabled.

Kernel memory corruption warrants an upstream Linux fix. Inside a qube the user-to-kernel boundary matters where `qubes-core-agent-passwordless-root` is removed, and in a hardened `sys-gui*` or dom0.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW on this tracker's scale, memory-safety hygiene in Qubes.  |
| Threat model | Outside: local `qubes`-group access to `/dev/xen/*` in the same domain |
| Shown by | `objdump` of the live kernel, 9 sanitizer regression harnesses, and a boot of the patched kernel as a PV dom0 |
| Upstream | The evtchn and privcmd fixes went to the Linux Xen maintainers on 11 and 12 December 2026, with no reply on the lists. The gntalloc and gntdev fixes were not sent. |
| Fix | Four per-driver patches in this repository |
| Workaround | Keep untrusted accounts out of group `qubes` |

## <a name="plain-english-summary-of-all-8-bugs"></a>The eight bugs

All eight are in Linux `6.18.63` and `6.18.64`. Seven were confirmed live with `objdump` on the Qubes OS 4.3.2 kernel `kernel-6.18.64-1.qubes.fc41.x86_64`, where `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}` are `0660 root:qubes`. The eighth is an upstream bug in code that Qubes builds without. 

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

[collapsed: Files, lines and mechanisms of the eight bugs]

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

`6.18.65-patched` booted as a PV dom0 kernel, and the `/dev/xen/gntdev` `mremap` fix was checked live ([Trace 35](../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt)). No privilege escalation on a default installation is claimed, because `%qubes` already has `NOPASSWD: ALL`.

Verification included line-by-line review (`v-w2-linux`), live `objdump` disassembly of the four driver modules on `6.18.64`, and 9 ASan/UBSan/TSan regression harnesses that fail before the fixes and pass afterward ([Trace 21](../../traces/21-asan-linux-61864-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.txt)). The defensive tests are in [`reproducers/fourth-pass/linux-dom0-xen-core/`](../../reproducers/fourth-pass/linux-dom0-xen-core/).

The tested package was `kernel-6.18.64-1.qubes.fc41.x86_64`, with `CONFIG_XEN_PV_DOM0=y`, `CONFIG_FIND_NORMAL_PAGE=y`, `CONFIG_XEN_GNTDEV_DMABUF=y`, `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_DEBUG_LIST=y`, together with the Linux `6.18.63` source.

See also [Advisory 39](39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md) (`S3b-03`–`S3b-06`) and [Advisory 48](48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md), whose `P2-06` fixes a `gntdev` `copy_to_user` deadlock and is rebased on `11331c`.

## Upstream

Status on 17 December 2026, from the [submission manifest](../../docs/audit-completion-and-submission-manifest-2026-12-11.md) and the [upstream status page](../UPSTREAM-STATUS.md):

| Patch | State |
|---|---|
| `11331b`, gntalloc | Not sent: the trigger stays in one domain |
| `11331c`, gntdev | Not sent, for the same reason |
| `11331d`, evtchn | The `BIND_STATIC` hardening went to Juergen Gross and Stefano Stabellini on 11 December 2026, as a two-patch RFC with a new `IOCTL_EVTCHN_STATUS` |
| `11331e`, privcmd | Sent on 12 December 2026 as `xen/privcmd: validate the VMA in privcmd_ioctl_mmap_resource()` ([RFC][rfc-mmap]), with the Xen security team in Cc. No reply on the lists, and no privcmd commit in Linux mainline since. |

A related fix, `xen/privcmd: forbid relocating privcmd VMAs with mremap()`, went to the same recipients on 12 December 2026 ([RFC][rfc-mremap]). The Xen security team answered it privately on 13 December, and there is no reply on the lists and no fix in Linux mainline. The upstream status page lists both privcmd reports with the note "Qubes OS not affected".

These bugs first went upstream in the bundled issue [QubesOS/qubes-issues#11331][i11331]. A maintainer asked for separate issues, so on 3 December 2026 it was narrowed to a `qrexec-daemon` bug, and on 12 December its policy-handler part moved to [#11399][i11399]. Pull request [QubesOS/qubes-core-qrexec#256][pr256] fixes those two `qrexec-daemon` bugs, not the kernel bugs on this page.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check tested whether these bugs or the related `qrexec-daemon` bug could give an attacker control of the instruction pointer (`RIP`).  The `/dev/xen/*` device nodes are reachable only by local `root` or `qubes` processes in the same domain. No tested case gave control, before or after the fixes (`PC_CONTROLLED = 0`).

[collapsed: Results, proof files and rerun command]

## Corrections to this page

On 12 December 2026 the file was renamed from `28-HIGH-LOCAL` to `28-LOW-LOCAL` to match the evidence.

On 12 December 2026 the upstream note was corrected: `#11331` was split as a maintainer asked, and its policy-handler part became `#11399`.

The 18 December 2026 correction removed the implication that `qubes-core-qrexec#256` fixed these kernel bugs. It fixes the two `qrexec-daemon` bugs, and the kernel fixes went to the Linux Xen maintainers instead, as [Upstream](#upstream) shows.

## Review records

[collapsed: Finding IDs and review]

[rfc-mmap]: https://lore.kernel.org/all/<email>/
[rfc-mremap]: https://lore.kernel.org/all/<email>/
[i11331]: https://github.com/QubesOS/qubes-issues/issues/11331
[i11399]: https://github.com/QubesOS/qubes-issues/issues/11399
[pr256]: https://github.com/QubesOS/qubes-core-qrexec/pull/256

Models used: finding and verification by Gemini 4 Neon, patches by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5.
