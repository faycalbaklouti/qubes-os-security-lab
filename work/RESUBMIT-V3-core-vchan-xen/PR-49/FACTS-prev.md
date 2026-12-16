# FACTS: QubesOS/qubes-core-vchan-xen#49 (revision on main 866285a)

Title stays: `vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs [bug:low]` (priority set
earlier; not a security item). Commit subject: "Defer opening libxenctrl outside dom0".

## Symptom
- A qube with restricted privcmd (kernel option `xen_privcmd.unrestricted` removed, the goal of
  QubesOS/qubes-issues#9717) doesn't start qrexec. With main, `qvm-start` fails after 150 s:
  "Cannot connect to qrexec agent for 150 seconds". On the stock VM kernel the boot hangs in
  `qubes-sysinit.service`. On a kernel with the RFC ioctl, `qubes-sysinit.service` fails, after
  the kernel logs "xen:xen_privcmd: No target domain found, blocking all hypercalls".
- Who: anyone trying to run qubes with restricted privcmd. Today Qubes ships unrestricted privcmd,
  so nobody hits it by default. It blocks #9717.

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
- With restricted privcmd and no ioctl, libvchan_is_open() falls back to the ring flags (EPERM
  only). Limit: a caller can then keep waiting after the peer is destroyed.
- If neither /dev/xen/evtchn nor libxenctrl can be opened, the peer check fails instead of
  treating the peer as alive.
- No local ioctl definition: no upstream Linux kernel has IOCTL_EVTCHN_STATUS yet (our RFC to
  xen-devel, 11 Dec 2026, has no reply). Built against today's headers, the ioctl code is compiled
  out.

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

- Decisive lines (branch with RFC headers, ioctl kernel, restricted privcmd):
  `qrexec-agent pid 623: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,`
  `caller exit=255 after 10 s` ; main on the same kernel: `qvm-start exit=1 after 153 s`,
  `Failed to start qubes-sysinit.service`.
- dom0, main vs branch vs revert: identical. qrexec-daemon, qubesdb-daemon and qubes-guid hold
  the #48 epoll watch plus 4 privcmd fds; 0 CPU ticks while their qube is paused; qrexec-client
  -w 5 exits 125 after 5 s; when their qube is killed while qrexec-daemon is blocked, all three
  are gone after 1.4 s (main 1372 ms, branch 1415 ms).
- Normal use in every qube that booted: 3 MB each way between qubes, five dom0 calls, a GUI
  window, shutdown; in dom0 50 MB each way with matching sha256, qvm-copy, GUI window.
- Untested: stubdomains (HVM), sys-gui, network qubes, Debian/Arch templates; the failure paths
  where /dev/xen/evtchn or libxenctrl can't be opened (code reading only).
- Proof: PROOF_URL

## References
- QubesOS/qubes-issues#9717, QubesOS/qubes-core-vchan-xen#48 (merged), the kernel RFC on
  xen-devel (lore link in the proof page).
