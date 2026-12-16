# Tracker note: the real fix behind QubesOS/qubes-core-admin#1029 (netvm change on an HVM with a stubdomain)

Written 16 Dec 2026 by Claude Opus 5.5 for the lane that picks this up. Nothing here has been started. It waits for ben-grande's answer to our reply on #1029 (his question: issue comment 7773044561), and new PRs stay paused until the rework of our open PRs is done. Full sources with file and line: `PR-1029/reply-ben/FACTS-libxl.md` in this lane dir.

## The problem in one paragraph

An HVM whose guest uses the emulated network card reaches its net qube through the stubdomain's own vif. A netvm change goes from qubesd to libvirt `detachDevice`/`attachDevice` to libxl NIC hot-remove/hot-add, and that path touches only the guest's domain. libxl builds the stubdomain's vifs only when it starts the stubdomain, so the stubdomain stays on the old net qube. #1029 refuses the change in qubesd as a stopgap.

## Two parts, and which needs which

1. libxl (Xen, `tools/libs/light/libxl_nic.c`): on a NIC hot-add or hot-remove for an HVM that has a stubdomain, add or remove the matching vif on the stubdomain too. `libxl_pci.c` already does this for PCI (add at lines 1688-1692 and remove at 2276-2289 in stable-4.19), so copy that structure, with the async aodev callback chaining. The stubdomain's vif config comes from `libxl__dm_vifs_from_hvm_guest_config()` (libxl_dm.c 2092-2108): reuse it per NIC instead of writing a second copy. Open questions: the devid and MAC of the stubdomain's vif, and the `-tap` ifname suffix. Also, a hot-added NIC on an HVM defaults to `LIBXL_NIC_TYPE_VIF` (libxl_nic.c 97-99), so the mirror should apply only when the domain has a stubdomain whose existing vif for that devid is being replaced. Check what libvirt passes as nictype on hot-attach before deciding; libvirt's source wasn't read for this note.
2. Stubdomain (`QubesOS/qubes-vmm-xen-stubdom-linux`, `rootfs/init`): bridge a vif that appears after boot into `br0` (today only a boot-time `eth0` is bridged, init 74-80, and `mdev` handles only USB, rootfs/gen 92), and restart or reconfigure `udhcpd` with the new gateway (today fixed from `-qubes-net:...gw=` at boot, init 81-97; qubesd fills it with the old netvm's `gateway`, templates/libvirt/xen.xml 203-212 at the #1029 head 5d9c809f). This needs a channel for the new gateway: a xenstore key written by qubesd or libvirt, or a qrexec call into the stubdomain. Pick one with the maintainers; it may also need a small qubes-core-admin change. A change to netvm none leaves the card with no uplink, and that case should still be tested.
3. Part 2 is only useful once part 1 exists.

## Channels

- libxl: no patches to Xen Project lists (Stefano Stabellini, xen-devel, 15 Dec). So it goes either as a bug report on xen-devel without a patch (what breaks, reproducer, libxl_nic.c vs libxl_pci.c, what the fix has to do, proof link), or as a patch in QubesOS/qubes-vmm-xen if ben or marmarek ask for it (marmarek asked us not to open qubes-vmm-xen PRs for upstream Xen fixes unless asked).
- Stubdomain: a QubesOS/qubes-vmm-xen-stubdom-linux PR, issue `QubesOS/qubes-issues#6829`, with tests in their own commit where the repo has any.

## End-to-end test plan

Same lab as the #1029 proof (`proof-for-publish/QubesOS__qubes-core-admin__1029-r3`): nested Qubes OS 4.3.2, Linux stubdomain, HVM with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`, UDP capture in old and new net qube during 20 s. Arms: signed packages; patched xen-libs only (expect the stubdomain's vif to move but no bridge or DHCP in the stubdomain); patched xen-libs plus stubdomain (expect traffic in the new net qube, none in the old); netvm none; normal use (PV, PVH, PV-driver HVM, restart of the HVM). The builds are xen from `qubes-vmm-xen` `release4.3` (Xen 4.19.6) and `qubes-vmm-xen-stubdom-linux`, on aws3 or aws4 after a capacity check; untried so far. #1029's qubesd refusal would have to be dropped or relaxed once both parts land.
