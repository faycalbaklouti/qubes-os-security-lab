# PLAN: QubesOS/qubes-core-vchan-xen#49 rewritten on main 866285a

Problem: outside dom0, libvchan opens libxenctrl (/dev/xen/privcmd) at init in every qrexec,
qubesdb and GUI agent, only to ask Xen whether the peer is alive (domctl fails there anyway, so
it falls back to EVTCHNOP_status). That keeps QubesOS/qubes-issues#9717 (restrict privcmd in
qubes) blocked: with restricted privcmd a qube doesn't boot.

Owner: `libvchan__check_domain_alive()` (peer alive) and `libvchan_is_open()` (own port still
interdomain) in vchan/io.c. Both already issue EVTCHNOP_status through `xc_evtchn_status()`;
that call is the only thing that needs privcmd outside dom0. Existing helpers:
`libvchan__domctl_alive()` (dom0 only), `libxenvchan_fd_for_select()` (the vchan's evtchn fd).
Siblings: `libvchan__watch_peer_death()` and `libvchan__arm_death_watch()` are dom0 only.
Places this patch changes: io.c (one new helper, the two owners, the NULL guard in
watch_peer_death, close), init.c (dom0 test, client's evtchn fd while waiting), private header.

## Options

A. One helper `libvchan__evtchn_status(ctrl, dom, port, &status)` that does EVTCHNOP_status:
   IOCTL_EVTCHN_STATUS on the evtchn fd when libxenctrl isn't open, else (or on ENOTTY/ENOSYS)
   `xc_evtchn_status()` with libxenctrl opened once on first use; EPERM when neither works.
   Both owners call it and keep their own result handling; nothing else changes.
   Dom0 test (`control_d` in /proc/xen/capabilities) static in init.c, true in stubdom.
B. The candidate's shape: ioctl wrapper, lazy-open helper and status-to-state helper, with the
   ioctl-then-xc logic written out in both owners (+179 -22).
C. Keep privcmd and only map EPERM from restricted privcmd to "can't tell". Smallest, but the
   agents still hold privcmd fds, which is what #9717 wants removed.

Trade-offs: A has one place per idea and the smallest diff that removes privcmd from the agents.
B is proven end to end but duplicates the fallback chain. C doesn't do what #9717 asks.

Maintainer preference, with evidence: marmarek prefers build-time decisions over runtime probes
("Runtime detection probably isn't worth it", #48), which is why the ioctl path is compiled for
all non-stubdom Linux builds and only falls back on ENOTTY (a kernel without the ioctl, the case
on every kernel today), rather than probing capabilities. He asked for the Xen mechanism that
scales and keeps dom0 on domctl (#48). The guide asks for small conventional code and
`#ifndef CONFIG_STUBDOM` like the rest of io.c.

Known limits, stated in the PR: no upstream Linux kernel has IOCTL_EVTCHN_STATUS yet (our RFC to
xen-devel got no reply); the local `#ifndef IOCTL_EVTCHN_STATUS` definition uses the next free
number ('E', 8). A dom0 whose /proc/xen isn't mounted would lose #48's watch (it's mounted on
Qubes dom0). With a kernel without the ioctl and restricted privcmd, a killed peer isn't noticed
(today such a qube doesn't boot at all).

Tests: the repository has no unit tests (CI builds packages). Proof is the end-to-end run on a
Qubes OS 4.3.2 lab: main, the branch, the branch reverted, with stock and ioctl VM kernels,
restricted and unrestricted privcmd, plus dom0 daemons and normal use, as VCHAN-49-REV ran it.

Choice after round 1: A, revised (see COUNCIL round-1/RESPONSES.md): the ioctl branch compiles
only when the headers define IOCTL_EVTCHN_STATUS (no local ABI definition); a client waiting
for its server opens /dev/xen/evtchn for one call instead of keeping a descriptor; an unreadable
/proc/xen/capabilities keeps the privileged path; verification as in point 6.
