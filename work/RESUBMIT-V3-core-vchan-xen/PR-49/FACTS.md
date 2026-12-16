# FACTS: QubesOS/qubes-core-vchan-xen#49 (revision on main 866285a)

Title: `Defer opening libxenctrl outside dom0 [bug:low]` (the commit subject plus the tag; the old
title named the ioctl, which today's builds compile out). Priority set earlier; not a security
item: #9717 is hardening, and no security impact is claimed for this patch.

## Symptom
- A qube with restricted privcmd (kernel option `xen_privcmd.unrestricted` removed, the goal of
  QubesOS/qubes-issues#9717) doesn't start qrexec. With main, `qvm-start` fails after 150 s:
  "Cannot connect to qrexec agent for 150 seconds". On the stock VM kernel the boot hangs in
  `qubes-sysinit.service`. On a kernel with the RFC ioctl, `qubes-sysinit.service` fails, after
  the kernel logs "xen:xen_privcmd: No target domain found, blocking all hypercalls".
- Who: anyone trying to run qubes with restricted privcmd. Qubes OS enables unrestricted privcmd
  by default, so default installs aren't affected. It's in the way of #9717 (one of the
  approaches discussed there; don't say #9717 "needs" this change).

## Cause
- Outside dom0 libvchan opens libxenctrl (/dev/xen/privcmd) at init for every vchan, only to ask
  Xen about the peer: domctl fails there, so it falls back to EVTCHNOP_status. With restricted
  privcmd that hypercall fails with EPERM, and libvchan_is_open() reports the vchan as
  disconnected.

## The change (one commit, tree 4871cd114c07, +108 -29 in 3 files)
- dom0 ("control_d" in /proc/xen/capabilities) and stubdomains open libxenctrl at init as
  before, so #48's domctl dying check and @releaseDomain watch don't change. Other qubes have no
  xenfs on /proc/xen, so they take the new path.
- One helper issues EVTCHNOP_status for both callers (the peer check and libvchan_is_open()):
  IOCTL_EVTCHN_STATUS on /dev/xen/evtchn when the build's Linux headers (<xen/evtchn.h>) define
  it and the running kernel has it; otherwise libxenctrl, opened on the first check.
- Two different failure cases; keep them apart in the text:
  1. The device the check needs can't be opened (/dev/xen/evtchn on the ioctl path, or
     libxenctrl): the helper returns -2, the peer check treats the peer as gone, and
     libvchan_is_open() reports disconnected, instead of waiting forever.
  2. libxenctrl opens, but Xen refuses the hypercall (EPERM, restricted privcmd, no ioctl): the peer
     check treats the peer as alive, and libvchan_is_open() relies on the ring flags alone. Limit: a
     caller can then keep waiting after the peer is destroyed.
- dom0 detection: libvchan recognizes dom0 by `control_d` in `/proc/xen/capabilities`; a missing
  file means "not dom0" (qubes don't mount xenfs). Keep this visible: it's how a reviewer sees
  which domains keep #48's path.
- No local ioctl definition: no upstream Linux kernel has IOCTL_EVTCHN_STATUS yet. Built against
  today's headers, the ioctl code is compiled out. (The RFC's lore link and its status are on the
  proof page only: leave the RFC submission history out of the body.)

## Why this design
- Only EVTCHNOP_status needs privcmd outside dom0, and both callers already issue it; one helper
  owns it. dom0 keeps the domctl path #48 relies on.
- The build picks the interface from the headers, like the Makefile picks Xen API differences
  (#39, #48); the running kernel may still answer ENOSYS, which falls back to libxenctrl.
- A smaller change (map EPERM to "can't tell") would keep privcmd open in every agent, which
  #9717 wants gone.

## Verification (bare-metal Qubes OS 4.3.2 host, KSM off)
- Where: Qubes release 4.3.2 on real hardware, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6,
  qubes-core-dom0 4.3.53, qubes-core-qrexec 4.3.15, qubes-gui-daemon 4.3.20; Fedora 44 qubes
  (qubes-core-agent 4.3.48). VM kernel 6.18.64-1.qubes.fc41, stock or with the RFC
  `xen-evtchn` module, each with privcmd unrestricted (default) or restricted. KSM off.
- Builds: RPMs built as packaged (rpm_spec in Fedora 41 and 44 containers): main, this branch,
  this branch against kernel-headers with the RFC ioctl, and the branch reverted (tree equal to
  main). gcc -Werror with and without HAVE_RELEASE_DOMAIN_DOMID_WATCH; `make -C test`; stubdom
  syntax check. clang fails on main too (init.c:84 bit-field warning, not touched here).
- Qubes (agents' /dev/xen descriptors; caller after its peer is killed with qvm-kill):

| libvchan build | VM kernel | privcmd | boots | privcmd fds in agents | caller after peer killed |
|---|---|---|---|---|---|
| main | stock | unrestricted | yes | 4 | exits after 10 s |
| main | stock / ioctl | restricted | no | - | - |
| branch, today's headers | stock or ioctl | restricted | yes | 3, opened at first check | still waiting at 60 s |
| branch, today's headers | stock | unrestricted | yes | 4, opened at first check | exits after 10 s |
| branch, RFC headers | ioctl | restricted | yes | none | exits after 10 s |
| branch, RFC headers | ioctl | unrestricted | yes | none | exits after 10 s |
| revert | stock | restricted | no | - | - |

- Precise result statements: the agents hold no privcmd fd only with BOTH the RFC headers and a
  kernel that has the ioctl (rows f1, f2). RFC headers on the stock kernel with restricted privcmd
  (row f4) held 3 privcmd fds, and its caller was still waiting at 60 s, like today's headers (p2,
  p3). With restricted privcmd main and the revert don't boot, and the branch boots.
- Body layout for the evidence (D2.1 item 5, one plain fold per run, the 7-row table stays on the
  proof page only): the bold Testing and verification spoiler (3-5 sentences: where, builds,
  before/after, the waiting limit, normal use in qubes and separately in dom0, untested scope,
  proof link), then these four plain folds with exactly these verbatim lines:
  - "Before: main, restricted privcmd":
    `qvm-start exit=1 after 153 s`
    `[    2.713470] xen:xen_privcmd: No target domain found, blocking all hypercalls`
    `Failed to start qubes-sysinit.service - Init Qubes Services settings.`
  - "After: this branch with RFC headers, kernel with the ioctl, restricted privcmd" (f1):
    `qvm-start exit=0 after 7 s`
    `qrexec-agent pid 623: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,`
    `caller exit=255 after 10 s (124 = still waiting at 60 s)`
  - "After: this branch with today's headers, restricted privcmd" (p2, the limit):
    `qvm-start exit=0 after 7 s`
    `qrexec-agent pid 619: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd,`
    `caller exit=124 after 60 s (124 = still waiting at 60 s)`
  - "dom0: main, then this branch" (two code blocks, main first):
    `qrexec-client -w 5 exit=125 after 5 s`
    `after d1 kill: qrexec-daemon_gone=1372ms qubes-guid_gone=1372ms qubesdb-daemon_gone=1372ms xl_clean=1372ms`
    and for the branch:
    `qrexec-client -w 5 exit=125 after 5 s`
    `after d1 kill: qrexec-daemon_gone=1415ms qubes-guid_gone=1415ms qubesdb-daemon_gone=1415ms xl_clean=1415ms`
- dom0, main vs branch vs revert: identical. qrexec-daemon, qubesdb-daemon and qubes-guid hold
  the #48 epoll watch plus 4 privcmd fds; 0 CPU ticks while their qube is paused; qrexec-client
  -w 5 exits 125 after 5 s; when their qube is killed while qrexec-daemon is blocked, all three
  are gone after 1.4 s (main 1372 ms, branch 1415 ms).
- Normal use in every qube that booted: 3 MB each way between qubes, five dom0 calls, a GUI
  window, shutdown. Separately, with each build in dom0: 50 MB each way with matching sha256,
  qvm-copy, GUI window (dom0 itself was not shut down; one dom0 boot for all runs).
- Untested: stubdomains (HVM), sys-gui, qubes with network, Debian/Arch templates; the failure paths
  where /dev/xen/evtchn or libxenctrl can't be opened (code reading only).
- Proof: PROOF_URL

## References
- QubesOS/qubes-issues#9717, QubesOS/qubes-core-vchan-xen#48 (merged), the kernel RFC on
  xen-devel (lore link in the proof page).
