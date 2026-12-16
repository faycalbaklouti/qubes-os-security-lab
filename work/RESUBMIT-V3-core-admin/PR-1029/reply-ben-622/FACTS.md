# Facts for the reply to ben-grande's review comment 4947011327 on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the PR head 5d9c809f59 (public, identical non-test and test tree to our prepared revision 0a6ccb7c: `git diff --stat` between them is empty), the Linux stubdomain source and our proof page for this PR.

## What we answer

ben-grande, inline review comment 4947011327 (16 Dec 13:58 UTC) on qubes/vm/mix/net.py line 622, the line `self.check_emulated_nic_netvm_change(newvalue)` at the top of `on_property_pre_set_netvm()`. Verbatim: "`detach_network` at the end. Does checking it here blocks switching netvm of any HVM?"

The reply goes in his review thread. ben knows qubesd, the stubdomain and the netvm code. Two or three sentences: the direct answer first (no, only an HVM whose guest still uses the emulated card), then why, then the evidence. No line numbers needed in the text except where they help; no process or lane names.

## Facts

1. No. The check refuses only when all of these hold (qubes/vm/mix/net.py 603-610 at 5d9c809f): the new netvm differs from the current one, the qube is running, it has a stubdomain (`stubdom_xid != -1`), and the stubdomain's xenstore directory `/local/domain/<stubdom_xid>/device/vif` lists an interface.
2. `stubdom_xid` is -1 for anything that isn't a running HVM with a device-model domain in xenstore (qubes/vm/qubesvm.py 1091-1113). So PV and PVH qubes and halted qubes never reach the xenstore read.
3. The Linux stubdomain removes its interface when the guest's PV network driver unplugs the emulated card: its `init` watches QMP for `DEVICE_DELETED` on `nic0` and runs `/etc/qemu-ifdown` (qubes-vmm-xen-stubdom-linux rootfs/init, about line 131, at 33cfacf), which unbinds `vif-0` and runs `xenstore-rm device/vif/0` (rootfs/qemu-ifdown 5-6). An HVM with PV network drivers therefore has an empty `device/vif` directory in its stubdomain and switches netvm while running as before.
4. Live check on a nested Qubes OS 4.3.2 system with the Linux stubdomain and the patched package: running PV, PVH and PV-driver HVM qubes changed to another net qube, to none and back, and their packets followed. Only the HVM booted with `module_blacklist=xen_netfront` (emulated card only) was refused. This is on the proof page linked from the PR body; don't add a link in the reply.
5. The unit test covers it too: `test_147_netvm_change_emulated_nic` (qubes/tests/vm/mix/net.py) ends by emptying the stubdomain's vif list and shows the netvm change then goes through.
6. On "`detach_network` at the end": the check is the first line so that a refused change touches nothing. Further down, a paused qube gets the `deferred-netvm-original` feature written (net.py 636-642), and the end calls `detach_network()` (net.py 651). Refusing at the top means neither happens.

## Leave out

libxl, the other review comment, timing, any URL, process names.
