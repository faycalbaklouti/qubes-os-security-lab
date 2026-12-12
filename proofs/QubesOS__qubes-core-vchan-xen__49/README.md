# QubesOS/qubes-core-vchan-xen#49: peer checks through IOCTL_EVTCHN_STATUS instead of privcmd

PR head tested: `50573168`, built as `qubes-libvchan-xen-4.2.8-1.fc44.l3pr49` and installed in a template clone. Stock: the official `qubes-libvchan-xen-4.2.8-1.fc44` (see `../BUILD.md`).

Environment: bare-metal Qubes OS 4.3.2 (bare-metal host), Xen 4.19.6, qube kernel 6.18.64-1.qubes.fc41, template `fedora-44-xfce`. Date: 2026-12-12.

## The kernel side

No Linux kernel has `IOCTL_EVTCHN_STATUS` today (an unknown `/dev/xen/evtchn` ioctl returns `ENOSYS`). To test the PR for real, the ioctl was added to the Qubes VM kernel's `xen-evtchn` module:

- `xen-evtchn-add-IOCTL_EVTCHN_STATUS.patch`: the kernel change, against `drivers/xen/evtchn.c` and `include/uapi/xen/evtchn.h` of Linux 6.18.64 (the same files as mainline). It passes `{dom, port}` to `EVTCHNOP_status` and returns the status. A descriptor restricted with `IOCTL_EVTCHN_RESTRICT_DOMID` may only ask about `DOMID_SELF` and its restricted domain. The ABI (`'E'`, 8, `{unsigned dom, port, status}`) is the one the PR defines.
- The module was built out of tree with the same compiler as the kernel (GCC 14.3.1, `kernel-devel-6.18.64-1.qubes.fc41`) and put into a copy of the VM kernel directory (`/var/lib/qubes/vm-kernels/6.18.64-1.fc41-l3evtchn`, everything else identical). Qubes using it log `loading out-of-tree module taints kernel` and show taint `OE`, which proves the patched module is the one loaded.
- "restricted" below means the kernel command line without `xen_privcmd.unrestricted` (a copy of `default-kernelopts-common.txt` without that word). Then the kernel logs `xen_privcmd: No target domain found, blocking all hypercalls`, which is the setting QubesOS/qubes-issues#9717 wants for qubes.

## What was run

Script `t49.sh`, raw output `run.log`, console excerpts `v49-*-console-excerpt.txt`. For each qube: start it, read `/name` from QubesDB, check the GUI agent, list the `/dev/xen` devices that `qrexec-agent`, `qubesdb-daemon` and `qubes-gui` hold open, then the peer-death check: the qube calls `test.L3Hold` (a 40 s service) in another qube and dom0 runs `qvm-kill` on that qube after 6 s. Then a normal call after the peer restarts, a 3 MB call in the other direction (this qube as the vchan client), and 5 dom0 -> qube calls.

## Result

| Qube | libvchan | Kernel | privcmd | Boots | privcmd held by agents | Caller after peer is killed |
|---|---|---|---|---|---|---|
| v49-1 | stock | stock | unrestricted (today's default) | yes | yes (4 fds each) | exits after 10 s (`vchan connection closed early`) |
| v49-2 | stock | with ioctl | restricted | **no**: `qubes-sysinit` hangs, `qvm-start` fails after 60 s (`Cannot connect to qrexec agent`) | n/a | n/a |
| v49-3 | **PR** | with ioctl | restricted | yes | **none** | exits after 10 s |
| v49-4 | PR | stock (no ioctl) | restricted | yes | yes, opened lazily (hypercalls blocked) | **still waiting at 60 s** (the documented fallback: ring flags only) |
| v49-5 | PR | stock (no ioctl) | unrestricted | yes | yes | exits after 10 s |
| v49-6 | PR | with ioctl | unrestricted | yes | none | exits after 11 s |

In every qube that booted, the normal call after the peer restart, the 3 MB call from the peer into the qube, and 5 dom0 -> qube calls worked.

So: with the PR and a kernel that has the ioctl, qubes run with restricted privcmd, hold no privcmd descriptor, and still notice a dead peer as quickly as today. On today's kernels (v49-5) nothing changes. With restricted privcmd but no ioctl (v49-4) qubes boot, but a peer that is destroyed without closing the vchan is not noticed; that combination should not be shipped.

## Second kernel variant

The audit already had a kernel patch for this ioctl, written for QubesOS/qubes-issues#9717 (`xen-evtchn-add-IOCTL_EVTCHN_STATUS-variant2.patch` here). It is stricter than the one above: `DOMID_SELF` queries only work for ports bound to the same file descriptor, a query about another domain must use port `~0U`, and Xen's `EINVAL` for that probe is returned as success (status closed). It also requires `CAP_SYS_ADMIN` for `IOCTL_EVTCHN_BIND_STATIC` and hardens `bind_evtchn_to_irq_chip()` in `events_base.c`, which is built into the kernel; only its `drivers/xen/evtchn.c` and uapi header parts could go into the module, so the `events_base.c` hunk was not tested. The module was built the same way (`xen-evtchn.ko` SHA-256 `1ab81efb...`). The cases that depend on the kernel were rerun with it (`run-kernel-variant2.log`, script `t49b.sh`):

| Qube | libvchan | Kernel | privcmd | Boots | privcmd held by agents | Caller after peer is killed |
|---|---|---|---|---|---|---|
| v49-1 | stock | stock | unrestricted | yes | yes | exits after 10 s |
| v49-2 | stock | variant-2 ioctl | restricted | **no** (`qvm-start` fails after 62 s, `qubes-sysinit` hangs) | n/a | n/a |
| v49-3 | **PR** | variant-2 ioctl | restricted | yes | **none** | exits after 10 s |
| v49-6 | PR | variant-2 ioctl | unrestricted | yes | none | exits after 10 s |

Same results as with the first variant: the PR works with both implementations of the ABI.

Not covered: the dom0 side (dom0 keeps libxenctrl by design) and stubdomains (`CONFIG_STUBDOM` build) were not run. The kernel ioctl is a lab patch and not in any upstream kernel yet; the PR is only useful once a kernel with this (or an equivalent) ioctl ships.
