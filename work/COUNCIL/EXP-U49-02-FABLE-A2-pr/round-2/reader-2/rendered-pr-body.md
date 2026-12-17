A compromised qube controls the contents of its own volume and can write a ZFS pool there. When the user runs `zpool import -a` in dom0, dom0 imports that pool and mounts its datasets where the qube chooses. On Qubes OS 4.3.2, dom0 mounted a dataset from a halted qube on the default LVM pool over `/usr/local/bin`, and the dom0 user's next `qvm-ls` ran the script from that dataset.

This requires ZFS in dom0 (opt-in) and a user running that command, e.g. for a backup pool. Even listing the qube's pool with `zpool import` makes the dom0 kernel load its configuration.

The Qubes OS udev rules set `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` on qube volumes to prevent udev probes, but `zpool import` ignores it.

With this patch, `zpool import` skips block devices before opening them if the flag is 1, udev hasn't processed them yet or the udev lookup fails. The check covers the default search, `-d`, `-s` and device paths stored in pool labels. Regular files aren't affected.

Reusing the udev mark avoids a second list of allowed devices. lvm2's list broke legitimate setups and needed follow-up fixes (QubesOS/qubes-issues#7344).

The check ignores device ownership. The rules also mark all loop devices and LVs named `vm-*`, so even `-d` no longer finds pools on them. A pool in an image file can still be imported with `zpool import -d <dir>`. Without the udev database (e.g. in a chroot), scans skip all block devices.

By default, libblkid still probes block devices, including qube volumes, for ZFS labels. The patch also filters `zpool import -d /dev`, which bypasses libblkid but shows kernel names such as `sdc` instead of stable names. Should the default search in dom0 scan `/dev` instead of using libblkid?

[collapsed: Testing and verification]

[collapsed: Before: zfs 2.4.5-1 from current-testing (logs/20-arm-1-stock.log)]

[collapsed: With this branch (logs/22-arm-2-patched.log)]

[collapsed: main built the same way (logs/26-arm-3-reverted.log)]

[collapsed: Normal use with this branch (logs/22-arm-2-patched.log section 4, 23-nolinks-patched.log, 24-setro-patched.log)]

[collapsed: Build and install (build/ci-build-pr.log, logs/21-install-pr.log)]

Fixes QubesOS/qubes-issues#ISSUE

Written with AI assistance: Claude Fable 5.2 wrote and built the patch from a first version by Claude Opus 5.5, Claude Opus 5.5 tested it, reworded the commit message and wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 reviewed the patch, GPT 6.3 Astra and Gemini 4 Neon reviewed the text, and nothing was checked by hand.
