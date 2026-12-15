1. The smallest fix is to give LVM in the initramfs a devices file that lists only dom0's PVs. For hostonly images that means copying the host's file. For no-hostonly images, which marmarek asked for on #255 ("providing list of devices for LVM via cmdline"), it means a cmdline hook that builds the file. The diff does only that: 2 files, +32 lines (`git diff --stat main fix/dracut-lvm-system-devices`, tree `f35a6e23`).

2. `install()` in `dracut/modules.d/90qubes-udev/module-setup.sh` owns the state, which is the initramfs copy of `/etc/lvm/devices/system.devices`. Two places supply it, and only one of them runs in any given image:
   - `module-setup.sh:8-9`: hostonly images copy the host file with `inst_multiple -H -o`.
   - `module-setup.sh:10-11`, plus `qubes-lvm-devices.sh:9-25`: no-hostonly images get the cmdline hook, which builds the file.

   They don't compute the same value. The host file has PVIDs and covers unencrypted PVs. The hook only knows the LUKS UUIDs on the command line. If either one were removed, a configuration that works now would break or lose protection (see 4). Inside the hook, `crypt_uuid` lines are written in one loop only (`:18-25`), and the `luks-` prefix is stripped in one place only (`:11`).

3. Searched:
   - In this repo, `dracut/` (`grep devices|lvm`): no existing LVM or devices-file handling.
   - In dracut 103, `modules.d/90lvm/module-setup.sh`: it copies `lvm.conf`, `lvmlocal.conf` and the system_id file, but never `system.devices`.
   - `modules.d/90crypt/parse-crypt.sh`: `_cryptgetargsname` and the `uuid##luks-` stripping are local to that module, which dom0's systemd-cryptsetup images don't use, so nothing there can be reused.
   - `inst_multiple -H -o`: 10 hits in `modules.d`. The patch already uses it.
   - The hook's preamble (`#!/bin/bash --`, `type getargs ... || . /lib/dracut-lib.sh`, `info`) and `inst_hook cmdline` follow `90qubes-pciback/qubes-pciback.sh` and its `module-setup.sh:11`.
   - Packaging: `spec.in:147` (`cp -r dracut/modules.d/*`) and the module's `/*` `%files` glob already cover the new file.

   This repository has no test fixture for dracut code (guide §3).

4. Nothing to delete:
   - The `else` hook branch is the part marmarek asked for.
   - The hostonly copy branch keeps hostonly images exact, including PVIDs and unencrypted PVs. Moving hostonly images to the hook as well would carry limitation L1 into the default GRUB path.
   - The LUKS1 and LUKS2 pair (`:23-24`) is needed: the LUKS version isn't known at cmdline time, and R3 boots LUKS1.
   - `luks.name`/`luks.uuid` without `rd.` (`:9-10`) prevents a false PV exclusion when the command line mixes forms (R6).
   - `mkdir -p` is needed, because a no-hostonly image has no `/etc/lvm/devices`.

   No unit tests were added, so no test only exercises a guard.

5. No-hostonly images whose command line names LUKS devices now refuse PVs outside those devices. That breaks a root LV on an unencrypted PV in a mixed VG (L1). The commit message states this limit, and the reply puts it to the assignee. Both image types gain console notices ("lvm.conf filter ignored", and "devices file none" in no-hostonly). There are no new options, no changed defaults, and no edits to existing tests or CI.

BLOCKING: none

NON-BLOCKING:
- `qubes-lvm-devices.sh:16` `info` line | Keep it. It is the only journal evidence that the hook ran, and U2 relies on it. It matches the `info`/`warn` use in `qubes-pciback.sh`.
- Guide §2 asks for a GPL header on new files | Leave it out. None of the 10 files under `dracut/` has one, and that rule cites `vmupdate/` files.

CHOICE: n/a
VERDICT: ship
