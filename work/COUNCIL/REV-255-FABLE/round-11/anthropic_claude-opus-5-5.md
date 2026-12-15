1. The smallest fix is to have LVM in both kinds of initramfs read a devices file that lists only dom0's PVs. Hostonly images get a copy of the host's file. No-hostonly images, which the signed UKI uses, build the file from the LUKS devices named on the command line, as marmarek suggested on #255 (https://github.com/QubesOS/qubes-core-admin-linux/pull/255, 2026-12-13). The diff does only that. It adds 6 lines to `module-setup.sh:7-12` and a 26-line hook, and no other file.

2. The state is `/etc/lvm/devices/system.devices` inside the initramfs. Two places produce it, and they never both run in the same image:
   - `dracut/modules.d/90qubes-udev/module-setup.sh:8-9` copies the host file when `$hostonly` is set (`inst_multiple -H -o`).
   - `module-setup.sh:10-11` installs `qubes-lvm-devices.sh` otherwise. That hook builds the file in `qubes-lvm-devices.sh:9-13`, by collecting `rd.luks.name`/`luks.name` and `rd.luks.uuid`/`luks.uuid` with the `luks-` prefix stripped, and writes it in `:15-26`.

   Nothing else in the diff computes, filters or schedules the same thing. The copy is kept separate from the hook because the host file has the PVIDs and also covers non-LUKS PVs, which the command line can't name. Both sources are needed for the same reason. systemd's generator strips the `rd.` prefix, so a mixed command line such as `rd.luks.uuid=A luks.uuid=B` would lose B if either name were dropped. Writing a LUKS1 and a LUKS2 line for each device is also needed, because the hook runs before the header can be read.

3. I searched the following:
   - **dracut-ng 103 `modules.d`:** no module copies or creates `system.devices`, and there are no `devicesfile` or `lvmdevices` options. `inst_multiple -H -o` is the dracut idiom for optional host files (90pcmcia, 90systemd-cryptsetup, 00systemd). `90lvm/lvm_scan.sh` only appends a `filter` built from the devices udev has already seen, so it doesn't restrict which PVs are scanned.
   - **This repository's `dracut/`:** `90qubes-pciback/qubes-pciback.sh` is the existing cmdline hook. The new hook follows its shebang, its `type getarg… || . /lib/dracut-lib.sh` line, its use of `info`, its `inst_hook cmdline` call and its 100755 mode.
   - **Udev rules:** `00-qubes-ignore-devices.rules` and `12-qubes-ignore-lvm-devices.rules` only set the udev disable flags. Neither limits which PVs LVM scans.
   - **Tests:** the repository has no test fixture for dracut or shell code.

   Nothing that exists already does part of this job.

4. I would delete nothing.
   - **Hostonly branch (`:8-9`):** needed. Without it, hostonly images would hit the same limit as no-hostonly ones (case L1) and lose the PVIDs.
   - **Empty guard (`:15`):** needed. It's a behaviour, not just a guard: an empty devices file would hide every PV and break unencrypted installs (case R8 boots like stock).
   - **`luks-` strip (`:11`):** needed. Dom0's default command line uses `rd.luks.uuid=luks-<uuid>`.
   - **`info` line (`:16`):** the only sign at boot that the hook ran, and the U2 proof uses it.
   - **Tests:** no tests were added to the repository, so none exercise only a guard.

5. Changes beyond the bug:
   - **No-hostonly images:** a root VG that needs a PV not named on the command line no longer boots (case L1). This is inherent to the design, and the commit message states it.
   - **Hostonly images:** the PV set is now fixed when the image is built. After `vgextend` onto a new PV, the image must be regenerated. The visible text doesn't say this.
   - **Console:** two new LVM notices appear at boot (the `lvm.conf` filter is ignored, and the hook's entries have no PVID). Neither stops the boot.
   - **Unchanged:** defaults, command-line options, packaging (the spec's glob already covers the new file), the Python code and its tests.

BLOCKING: none

NON-BLOCKING:
- `module-setup.sh:7` comment "limit LVM in the initramfs to dom0's own PVs" | It's only accurate for the hostonly branch, since the no-hostonly hook limits LVM to the LUKS devices on the command line. Delete the line; the hook's header comment already explains the no-hostonly case.
- The hostonly devices file is now fixed at build time (`module-setup.sh:9`) | Say in one clause of the PR text or reply that `dracut -f` is needed after `vgextend qubes_dom0`. This is text only; the code doesn't change.

CHOICE: n/a

VERDICT: ship
