# Plan: revision of QubesOS/qubes-core-admin-linux#255 after the maintainer's review

## Problem

#255 (head `696df560`) copies dom0's `/etc/lvm/devices/system.devices` into hostonly initramfs images, so LVM there no longer activates an unencrypted `qubes_dom0` volume group from another disk while the initramfs waits for the LUKS passphrase. marmarek, 13 Dec: "This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline." The signed image (qubes-vmm-xen-unified) embeds an initramfs built with `dracut --no-hostonly` on the build host, so only the kernel command line can tell it which devices are dom0's.

## Facts (sources in CONTEXT.md)

1. dom0's command line already names the PV of a default (encrypted) install: `rd.luks.uuid=luks-<UUID>`. The opened device has the device-mapper UUID `CRYPT-LUKS2-<UUID without dashes>-luks-<UUID>`, and that string is the `IDTYPE=crypt_uuid IDNAME=` of dom0's own devices-file entry.
2. lvm2 2.03.25 needs only `IDTYPE` and `IDNAME` on a devices-file line. An entry without a PVID is matched by device ID only; LVM's search for a PVID on other devices skips it.
3. A generic image has no `/etc/crypttab` (dracut 103 copies it only when `$hostonly`), so there the mapping is named `luks-<UUID>`, or as `rd.luks.name=<UUID>=<name>` says. dracut's own `parse-crypt.sh` pairs these two options and waits for `dm-uuid-CRYPT-LUKS?-*<UUID>*`, LUKS1 or LUKS2.
4. A PV dom0 gets at most 1024 bytes of command line from Xen; the default 4.3.2 line is about 245 bytes.

## Options

A. A new option that carries devices-file entries (commit `7f5491d4` of the earlier lane): `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>` per PV, a cmdline hook that writes the devices file from it, and a `cmdline()` generator for `dracut --print-cmdline`. 87 added lines, 2 files.
- For: covers any PV type in a generic image (partition, md).
- Against: nothing writes the option, so the unified image stays unprotected until the installer, an upgrade step for existing installs, or `25_unified_xen_linux` is changed in another repository; the PR has to ask which. On a default install the option repeats what `rd.luks.uuid=` already says, in 109 more bytes of the 1024. The generator (44 lines, its own all-or-none and mapping-name rules) has no caller in Qubes.

B. No new option. In a generic image a cmdline hook writes the devices file from the LUKS devices the command line already names (`rd.luks.uuid=`, `rd.luks.name=`): one `crypt_uuid` line each for LUKS1 and LUKS2, no PVID. A hostonly image keeps the host's file, with the code of `696df560`. About 20 added lines in `90qubes-udev`, 2 files.
- For: the unified image is protected on every default install once it is rebuilt, with no change to the installer, to upgrades or to grub, and no longer command line. It reuses `getargs` from dracut-lib, the option the installer writes, and LVM's devices file, which dom0 and the hostonly image already use.
- Against: when the command line names LUKS devices, LVM in a generic image sees PVs only on them. A root VG with a PV elsewhere (an unencrypted PV added to it, md on top of LUKS) would not boot from the unified image. An unencrypted install has nothing on the command line that identifies its PV, so a generic image gets no list there and behaves as today; by reading LVM, the two same-named VGs are then visible together and activation by name fails, which is a failed boot and not a foreign root (not tested).
- Considered and dropped: an `lvm.conf` `global_filter` on `/dev/disk/by-id/dm-uuid-CRYPT-LUKS?-<UUID>-*` would not depend on the mapping name, but LVM ignores regex filters once a devices file is in use, and the hostonly image and dom0 use the devices file: two mechanisms for one job.

C. B in every image, without the hostonly copy.
- For: one code path.
- Against: in a hostonly image the mapping name comes from the host's `/etc/crypttab`. A custom name there, or md on LUKS, boots today with the copied file and would stop booting, on existing installs and not only in the unified image.

D. An `rd.lvm.devices=`-like option in upstream dracut's `90lvm`: not Qubes' to decide, and dom0 ships Fedora 41's dracut 103.

Sub-decisions for B:
1. One commit that replaces `696df560` (the same copy code plus the hook, force-push with lease), or a second commit on top. The hook is the `else` of the copy's `if [[ $hostonly ]]`, and `696df560` carries a `Co-authored-by` trailer we no longer use.
2. Install the hook only in non-hostonly images (decided at build time), or always and let it act when the image has no devices file (decided at boot). The second also covers a hostonly image built before the host had a devices file, but there the crypttab-name problem of C applies.
3. Read `rd.luks.name=` too (4 more lines), or only `rd.luks.uuid=`, the option the installer writes.

## What the maintainers would prefer

B, as one commit, with the split at build time and with `rd.luks.name=`.
- marmarek named the mechanism as a guess ("I guess that means"). B takes the list from the command line, as he says, without a new interface that he would then have to carry through the installer and upgrades.
- The repository's guide, section 7: "Use the helper that exists" (dracut's helpers in modules, #85) and "Don't break other callers and setups ... no-hostonly and UKI initramfs". C breaks hostonly setups that the copy handles. A states one device twice on the command line; his remark of 14 Dec on qubes-core-admin#999, "the amount of duplication", points the same way.
- He asks for fixups to be squashed (#237, #85) and merges the branch as it is, so one commit.
- Sub-decision 3: dracut's `parse-crypt.sh` pairs `rd.luks.uuid=` with `rd.luks.name=`; without it a renamed mapping would stop booting from the unified image.

## Must keep working

Normal boot from a hostonly and from a generic initramfs; a qube start; a second LVM pool on another disk; a Btrfs install (no LVM); a generic image whose command line has no `rd.luks.uuid=`.

## Test

The proof of the earlier lane, rerun with the new commit: a private nested Qubes OS 4.3.2 lab, RPMs built from the commit, a second disk with an unencrypted `qubes_dom0` VG. Three arms (stock, patched, reverted) for the generic initramfs taken from a unified image and for the hostonly one, then the list above. The written file is also checked against real LUKS1 and LUKS2 devices with LVM 2.03.25.
