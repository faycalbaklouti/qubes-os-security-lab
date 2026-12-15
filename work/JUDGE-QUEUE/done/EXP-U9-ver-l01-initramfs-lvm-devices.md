# EXP-U9-ver-l01-initramfs-lvm-devices: posted (judge JQ15-U9)

- Issue: https://github.com/QubesOS/qubes-issues/issues/11407 (GraphQL createIssue, Bug report template; `P: default`, type Bug)
- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/255, head 696df560a7300ecc67446715da8faf8e235d60e2, signed C639016166787AC6, code-signing success, mergeable
- Tree 7f32a55ab837ad54ce05279a415d083f38fd5b40 = lane commit 169fcb7 (message rewritten, author email fixed).
- New end-to-end evidence (the lane's "after" image was a hand-made cpio overlay): patched module run by dracut on the aws4 lab dom0 itself via a dracutbasedir copy (rpm -V clean), image differs from stock only by etc/lvm/devices/system.devices; booted with that dom0's Xen/kernel in KVM, PV with the real PVID. A stock -> sdb root (dm-0), B patched -> encrypted root (dm-1, sdb rejected), C patched single disk -> encrypted root. Published: tracker f98c00d proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices-dom0-built/.
- Workaround (`install_optional_items` drop-in) verified on the same dom0 with a temp --confdir before posting.
- Freshness: no system.devices/OEM/second-disk issue in qubes-issues (QSB/7255/8206/8563 searches); main f2120f6; merge-tree clean with all open PRs (#166 touches only 90qubes-pciback); release4.3 has identical 90qubes-udev.

Maintainer-view (dracut/LVM) findings:
1. Upstream dracut (Fedora 41 dracut-103 90lvm and dracut-ng main 70lvm) copies lvm.conf, lvmlocal.conf and the system_id file only, never the devices file; lvm_scan instead appends a filter accepting every PV udev saw. Red Hat KB 7143129 documents the same gap on RHEL 9+. Likely reason distros leave it out: IDs pinned in the initramfs break boot after disk clone/replacement (VergeOS KB on RHEL 9 clones).
2. IDTYPEs on real 4.3.2 installs: encrypted lab dom0 -> crypt_uuid (stable across port moves and clones); unencrypted bare-metal perf2bm -> sys_wwid eui.* PART=4 (changes with a new disk). File is created by LVM on first boot ("Created by LVM command lvs", HOSTNAME=dom0), so the installer's initramfs lacks it; the stock initramfs regenerated on 12 Dec still lacked it.
3. With the file, lvm_scan's appended filter is ignored and LVM logs "Please remove the lvm.conf filter..." each boot (harmless). Non-hostonly: excluded by -H and the guard. Btrfs: no file/no lvm module, no effect. Non-root dracut (#8206): -r guard, exit 0 (container test). RAID/MD not tested.
4. Trade-offs stated in the PR: unencrypted install cloned to a new disk needs lvmdevices fix from the dracut shell (running dom0 already needs it); PVs added to qubes_dom0 later need an initramfs regen.
5. Residual not addressed: a second disk carrying a LUKS header with the same UUID gives a passphrase failure (DoS), not a bypass; kept out of the posts.
Decision: PR is small, correct for the default encrypted case, trade-off disclosed -> issue + PR. Priority [sec:mid] (needs a writable second internal SATA/NVMe disk; USB excluded by hostonly).
