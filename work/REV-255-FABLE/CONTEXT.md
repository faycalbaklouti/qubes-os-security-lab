# Context for the council: QubesOS/qubes-core-admin-linux#255

Read on 14 Dec 2026 through the anonymous GitHub API and from local clones. Paths below are on this host (aws2).

## The pull request

- https://github.com/QubesOS/qubes-core-admin-linux/pull/255, "dracut: include the LVM devices file in hostonly initramfs [sec:mid]", open, one commit `696df560a7300ecc67446715da8faf8e235d60e2` on `main` `f2120f69`. It fixes QubesOS/qubes-issues#11407.
- The whole diff of that commit (file `pr255.diff` next to this one): three lines in `dracut/modules.d/90qubes-udev/module-setup.sh`:

      if [[ $hostonly ]] && [[ -r "$dracutsysrootdir/etc/lvm/devices/system.devices" ]]; then
          inst_simple -H /etc/lvm/devices/system.devices
      fi

- The thread has one comment and no review. marmarek (MEMBER), 2026-12-13T20:45:39Z, in full:
  "This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline."
  He assigned the PR to himself two minutes later.
- The attack the PR is about: an unencrypted volume group named `qubes_dom0` on a second internal disk (written by a qube the disk was attached to, a dual-boot OS, or an evil maid). The stock initramfs activates its `root` LV while it waits for the LUKS passphrase, and dom0 then boots that root with the real LUKS container unlocked.

## The revision under review

- One commit that replaces `696df560`: `e725f8333e7b2a3f1fd77c417260a69b5ffb1278`, tree `f35a6e23e7554513029fef6bdf44459b9eaecf7e` (the file `0001-*.patch` in this round's inputs is `git format-patch` of it). The tests and the first shape round (round 5) ran on `f339b8a4`, which has the same tree; only the commit message changed since, and the final shape round (round 11) judged `e725f833` itself. The plan it follows is `PLAN.md`; the answers to the earlier rounds are `round-1/RESPONSES.md` (plan), `round-2/`, `round-4/` and `round-6/RESPONSES.md` (patch), `round-10/RESPONSES.md` (arbiter), `round-5/` and `round-11/RESPONSES.md` (shape), `round-8/`, `round-9/`, `round-13/` and `round-14/RESPONSES.md` (PR text) and `round-3/`, `round-7/`, `round-12/` and `round-15/RESPONSES.md` (reply) under `/srv/lanes/council/REV-255-FABLE/`. The final test results are in `test-results.md`.
- The reply that goes out with the push is `reply.md`. It says what the revision adds for no-hostonly images, states the limit of the hook and what happens when the command line names no LUKS devices, and asks marmarek whether the hook should also read an explicit list of devices.
- Council round 10 was an arbiter round on the one point that stayed open through the patch rounds 2, 4 and 6 (GPT 6.3 Astra: ask marmarek before pushing). Two of three critics chose to push the revision together with the question; the record is `round-10/RESPONSES.md`.
- The copy for hostonly images is now one call, `inst_multiple -H -o /etc/lvm/devices/system.devices`, in the first branch of `if [[ $hostonly ]]`. dracut 103 uses `inst_multiple -H -o` for optional host files in eight places (`grep -rn 'inst_multiple -H -o' /srv/lanes/REV-255-FABLE/src/dracut-ng/modules.d`). A hostonly image built with the new module is byte-identical to one built with `696df560`'s module (`test-results.md`).

## The repository's dracut code (clone: /srv/lanes/REV-255-FABLE/src/qubes-core-admin-linux; branch `fix/dracut-lvm-system-devices` is the revision, `pr255` the current PR head)

- `dracut/modules.d/90qubes-udev/module-setup.sh` on `main`: 7 lines, installs three udev rules. `dracut/dracut.conf.d/qubes-disable-block-scan.conf` adds the module to every image.
- `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`: the repository's existing cmdline hook. It is `#!/bin/bash --`, starts with `type getarg >/dev/null 2>&1 || . /lib/dracut-lib.sh`, uses bash syntax (`[[ =~ ]]`, `${var//,/ }`), reads `rd.qubes.hide_pci`, `rd.qubes.dom0_usb` and `rd.qubes.hide_all_usb` with `getarg`/`getargbool`, logs with `info`/`warn`, and is installed with `inst_hook cmdline 02 "$moddir/qubes-pciback.sh"`.
- None of the 10 files under `dracut/` has a licence or copyright header.
- Packaging: `cp -r dracut/modules.d/*` and `%{_dracutmoddir}/90qubes-udev/*` in `rpm_spec/core-dom0-linux.spec.in`, so a new file in the module directory needs no Makefile or spec change. No shellcheck job runs in this repository's CI.

## The signed unified image (clone: /srv/lanes/REV-255-FABLE/src/qubes-vmm-xen-unified, 72758f9)

- `vmm-xen-unified.spec.in:47`: `dracut --no-hostonly --kver ...` on the build host, then `uki-generate` and signing.
- `25_unified_xen_linux:128`: `chainloader ... -- placeholder root=${linux_root_device_thisversion} ro ${args}`, where `args` is `${GRUB_CMDLINE_LINUX} ${GRUB_CMDLINE_LINUX_DEFAULT}`.
- dom0's command line on a default 4.3.2 install: `placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb` (about 245 bytes).
- dom0's devices file there: `IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=...`.

## dracut 103 (clone: /srv/lanes/REV-255-FABLE/src/dracut-ng, tag 103; dom0 has dracut-103-4.fc41)

- `modules.d/90crypt/module-setup.sh:93`: `if [[ $hostonly ]] && [[ -f $dracutsysrootdir/etc/crypttab ]]; then` (the only place that puts `/etc/crypttab` into an image).
- `modules.d/90lvm/module-setup.sh`: copies `/etc/lvm/lvm.conf` and `lvmlocal.conf` with `inst_simple -H` when `$hostonly`; never the devices file. Its own hook: `inst_hook cmdline 30 "$moddir/parse-lvm.sh"`. `lvm_scan.sh` activates the LVs named by `rd.lvm.lv=` by name and appends its own `filter` to `lvm.conf`.
- `modules.d/98dracut-systemd/dracut-cmdline.sh`: `:13` `remove_hostonly_files` on `rd.hostonly=0`; `:51` `source_hook cmdline` (hooks are sourced by `/bin/sh`, which is bash in dom0's initramfs, and run before udev starts); last lines: `export -p > /dracut-state.sh` (exported variables only).
- `modules.d/99base/dracut-lib.sh:274`: `getargs` takes several option names and prints one value per line. With systemd, `info` writes to the unit's stdout, so to the journal.

## systemd 256 (file: /srv/lanes/REV-255-FABLE/src/cryptsetup-generator-v256.c; dom0 has systemd-256.17)

- `:927`: the generator parses the command line with `PROC_CMDLINE_STRIP_RD_PREFIX`, so `rd.luks.uuid=` and `luks.uuid=`, `rd.luks.name=` and `luks.name=` are the same to it in the initramfs.
- `:689`: `get_crypto_device(startswith(value, "luks-") ?: value)`; `:782`: `sscanf(value, "%m[0-9a-fA-F-]=%ms", &uuid, &uuid_value)` for `luks.name=`; `:889`: `d->name = strjoin("luks-", d->uuid)` when no name was given; `:894`: `device = strjoin("UUID=", d->uuid)`.

## lvm2 2.03.25 (clone: /srv/lanes/REV-255-FABLE/src/lvm2, tag v2_03_25; dom0 has lvm2-2.03.25-4.fc41)

- `lib/device/device_id.c:1267`: "These two are the minimum required." `if (!idtype || !idname) continue;` (`DEVNAME`, `PVID`, `PART`, `VERSION`, `HOSTNAME` are optional). `:1590`: a version is parsed only when one was read.
- `lib/device/device_id.c:3740-3744`: the search for a missing entry's PVID on other devices starts with `if (!du->pvid) continue;`.
- `lib/device/device_id.c:786-789`: for `crypt_uuid` the device's ID is its device-mapper UUID; `:2547`: compared with `strcmp`.
- Compiled-in defaults in dom0 (`lvmconfig --typeconfig default`): `use_devicesfile=1`, `device_ids_refresh=1`.

## Xen

- `xen/include/public/xen.h:858` (stable-4.19): `#define MAX_GUEST_CMDLINE 1024`, the size of `start_info.cmd_line` that a PV dom0 gets.

## Maintainers' norms that bear on the choice

- The repository guide (file listed by the council tool), sections 2, 5, 7 and 8.
