# Defensive fixes for the console ESC filter, block hotplug state and the HVM stubdomain

This bundle fixes four small defects in dom0 console and block hotplug code and in the HVM stubdomain. It has five commits in two repositories. None of the defects is a QSB. Each is a functional or hardening bug. The patches stay in our tracker and are not submitted anywhere.

## What is in the bundle

| Repository | Patches | Fixes |
|---|---|---|
| `qubes-vmm-xen` | 2 | the ESC filter of the Xen console client, the stored state of the block hotplug script |
| `qubes-vmm-xen-stubdom-linux` | 3 | the `add-fd` helper, the USB rule in `mdev.conf` |

The `patches` directory has one folder per repository with the `git format-patch` files in apply order. The two `qubes-vmm-xen` patches edit the Xen patch files 1009, 1001 and 1005, as a maintainer would. The file `trees.json` holds the base commit, the head commit and the tree hash of each repository. The script `verify.sh` applies the patches to clean clones and runs the checks in `harnesses`.

## The four fixes

**1. Console ESC filter.** Xen patch 1009 makes `xenconsole` replace ESC bytes from the domain with dots. A domain then cannot send escape sequences to the terminal of dom0. In the option parser the `e` case had no `break`. Every use of `--escape` then fell into the `r` case and switched the replacement off. That includes `xl console -e`. The commit adds the missing `break`. The attacker is a qube that controls its console output. The dom0 user must pass a custom escape key. The terminal emulator must then have a bug. I did not test an emulator bug.

**2. Block hotplug state.** Xen patch 1001 stores the loop device of a file-backed disk under `/run/xen-hotplug` and never deletes it. If the `remove` action runs twice, the second run calls `losetup -d` on the stored name. By then the kernel may have given that loop device to another qube. The commit deletes the stored files on `remove`, for block devices, files and the empty type. It detaches only when a loop device is still recorded. Patch 1005 needs the stored path when it triggers udev, so the files go after that call.

**3. The add-fd reply.** In the stubdomain, `add-fd` hands a file descriptor to QEMU and waits until some data contains the string "42". The QMP greeting can contain it, for example in a version number, and `add-fd` then exits before QEMU answers. When the reply is split across two reads, the string is never found and `add-fd` waits for the end of the stream. The helper now keeps the data until a full line is there and looks at each line. The init script passes the member that only the reply has, `"id": 42}`. A first commit makes the file build with `-Wall -Wextra -Werror`. It also rejects a socket path of 108 bytes or more, which the old copy cut off or left without a NUL.

**4. USB rule.** The rule for `/bin/qusb.sh` in `mdev.conf` matched bus and device numbers from 001 to 009 only. USB device numbers grow with every attach and reset. From the tenth device on, the rule did not match and the device never reached the guest. The rule now matches all three-digit numbers. Device 001, the root hub, stays out as before.

## Left out

- Earlier bundles cover the PCI config write in the stubdomain QEMU, the dummy power supply module, the brightness service and the udev script of `qubes-linux-utils`.
- The `echo $p` in patch 1001 is unchanged. Only block devices read the stored path back, and their names have no spaces.
- Patch 1005 already uses `/sys/class/block` for the partition test. Only the `qubes-linux-utils` script used `/sys/block`, so nothing changes in 1005 for that.
- The kernel log, the audio binding and the vsock proxy of the stubdomain belong to other bundles. These commits do not touch them.

## How it was checked

The file `verification.log` is the output of `verify.sh`, run from a copy of this directory. Both patch sets applied to their base commits and gave the tree hashes in `trees.json`. The 61 Xen patches of the old and the new series apply to the Xen 4.22.1 release tarball.

The console client is the unmodified `main.c` of both Xen trees, built with stub Xen libraries and run against a pty. In the base tree `--escape ^a` passes the raw ESC byte. In the patched tree it passes a dot, like the default does.

The block script is the real one. It runs in a sandbox with stubs for the store, `losetup` and `udevadm`. Two `remove` runs call `losetup -d` twice in the base tree and once in the patched tree. No stored files remain. The block device case runs only as root.

The mdev check matches the rule from `rootfs/gen` against 48 bus and device numbers. The base rule matches 4, the patched rule 42, which is all except device 001. The `add-fd` check runs both binaries against a mock QMP socket. The base binary stops at a greeting with "42" and waits after a split reply. The patched binary does neither and builds with the sanitizers on.

I did not boot a stubdomain, build its root filesystem or run a patch on a live Qubes OS system. The QMP token follows the JSON that QEMU writes, `{"return": {}, "id": 42}`. I did not run QEMU for this. The block check uses a stub for `losetup`, so no real loop device was involved.

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, harnesses and this README, and Gemini 4 Carbon reviewed them, without hand checks.
