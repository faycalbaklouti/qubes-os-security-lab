# Context for the council: QubesOS/qubes-anaconda#43

Read-only copies on this host:
- qubes-anaconda at main 388f85b, with the PR heads as `pr/42` and `pr/43`: `/srv/lanes/RESUBMIT-CODE-anaconda/scratch/ref/qubes-anaconda`
- anaconda 41.35 with the 47 Qubes patches applied (one commit each): `/srv/lanes/RESUBMIT-CODE-anaconda/scratch/src/stock`
- the PR as it is today: `current-pr43.diff` and `current-pr43-commit-message.txt` next to this file

The PR itself has no review and no comment.

## The maintainers on the issue (QubesOS/qubes-issues#11406)

- marmarek, 2026-12-12 19:01 UTC, then closed as not applicable: "This is very much intentional for unattended installation from trusted installation image. If user doesn't mean to use that, still have the menu (with 60s timeout) to select a different one. And the entry is hidden if OEM install device is not found."
- marmarek, 19:03 UTC, reopened: "Hm, wait, you meant OEMDRV (which isn't visible in the boot menu), not QUBES_OEM. Ok, we can disable OEMDRV as an extra hardening (but if your system was compromised before, malware could still hide in firmware, and qubes installer can do nothing about it)."
- andrewdavidwong, 13 Dec: labels `C: installer`, `security`, `diagnosed`, `pr submitted`, `affects-4.3`; assigned to faycalbaklouti.
- Later comments (ryrona2, marmarek, chris64322) discuss firmware persistence, not the patch.

## The code the patch removes (patched tree, before Patch0048)

`dracut/kickstart-genrules.sh`:

```sh
     1	#!/bin/sh
     2	# generate udev rules for fetching kickstarts.
     3	
     4	. /lib/anaconda-lib.sh
     5	
     6	case "${kickstart%%:*}" in
     7	    http|https|ftp|nfs|urls)
     8	        # handled by fetch-kickstart-net in the online hook
     9	        wait_for_kickstart
    10	    ;;
    11	    cdrom|hd) # cdrom, cdrom:<path>, hd:<dev>:<path>
    12	        splitsep ":" "$kickstart" kstype ksdev kspath
    13	        if [ "$kstype" = "cdrom" ] && [ -z "$kspath" ]; then
    14	            kspath="$ksdev"
    15	            when_any_cdrom_appears \
    16	                fetch-kickstart-disk "\$env{DEVNAME}" "$kspath"
    17	        else
    18	            ksdev=$(disk_to_dev_path "$ksdev")
    19	            when_diskdev_appears "$ksdev" \
    20	                fetch-kickstart-disk "\$env{DEVNAME}" "$kspath"
    21	        fi
    22	        # "cdrom:" also means "wait forever for kickstart" because rhbz#1168902
    23	        if [ "$kstype" = "cdrom" ]; then
    24	            # if we reset main_loop to 0 every loop, we never hit the timeout.
    25	            # (see dracut's dracut-initqueue.sh for details on the mainloop)
    26	            #
    27	            # Stop this behavior when kickstart is already processed otherwise we
    28	            # will get into infinite loop in Dracut because of 5 sec wait for OEMDRV
    29	            # feature.
    30	            # See rbhz#2209599 for more info
    31	            echo "[ -e /tmp/ks.cfg.done ] || main_loop=0" > "$hookdir/initqueue/ks-cdrom-wait-forever.sh"
    32	        fi
    33	        wait_for_kickstart
    34	    ;;
    35	    "")
    36	        if [ -z "$kickstart" ] && [ -z "$(getarg inst.ks=)" ]; then
    37	            when_diskdev_appears "$(disk_to_dev_path LABEL=OEMDRV)" \
    38	                fetch-kickstart-disk "\$env{DEVNAME}" "/ks.cfg"
    39	            wait_for_disks
    40	        fi
    41	    ;;
    42	esac
```

`dracut/driver-updates-genrules.sh` lines 1-30:

```sh
     1	#!/bin/bash
     2	
     3	command -v wait_for_dd >/dev/null || . /lib/anaconda-lib.sh
     4	
     5	# Don't leave initqueue until we've finished with the requested dd stuff
     6	[ -f /tmp/dd_todo ] && wait_for_dd
     7	
     8	DD_OEMDRV=""
     9	if [ -f /tmp/dd_interactive ]; then
    10	    initqueue --onetime --settled --name zz_dd_interactive \
    11	        systemctl start "driver-updates@$(find_tty).service"
    12	else
    13	    # Only process OEMDRV in non-interactive mode
    14	    DD_OEMDRV="LABEL=OEMDRV"
    15	fi
    16	
    17	DD_DISKS=""
    18	if [ -f /tmp/dd_disk ]; then
    19	    DD_DISKS=$(cat /tmp/dd_disk)
    20	else
    21	    debug_msg "/tmp/dd_disk file was not created"
    22	fi
    23	
    24	# Run driver-updates for LABEL=OEMDRV and any other requested disk/image
    25	for dd in $DD_OEMDRV $DD_DISKS; do
    26	    # ..is this actually a disk image that already exists inside initramfs?
    27	    if [ -f "$dd" ]; then
    28	        # if so, no need to wait for udev - add it to initqueue now
    29	        initqueue --onetime --name dd_initrd \
    30	            driver-updates --disk "$dd" "$dd"
```

`dracut/anaconda-lib.sh` lines 441-455 (`wait_for_disks`):

```sh
wait_for_disks() {
    # Allow up to 'inst.wait_for_disks' seconds for disks to be enumerated and
    # related udev rules to execute (defaults to 5 seconds, 0 disables the
    # feature). This prevents dracut-initqueue from finishing early.
    # Since a 0.5 second delay is used between two runs of dracut-initqueue, we
    # force the latter to retry up to twice the value configured, e.g:
    # 'inst.wait_for_disks=15' --> force looping 30 times at least
    # 'inst.wait_for_disks=0'  --> force looping 0 times (so no wait time)
    finished_hook="$hookdir/initqueue/finished/wait_for_disks.sh"
    [ -e "$finished_hook" ] && return
    DISKS_WAIT_DELAY=$(getargnum 5 0 10000 inst.wait_for_disks)
    DISKS_WAIT_RETRIES=$((DISKS_WAIT_DELAY * 2))
    echo "[ \"\$main_loop\" -ge \"$DISKS_WAIT_RETRIES\" ]" > "$finished_hook"
}
```

Driver-update RPMs are read with checks off, `dracut/dd/rpmutils.c` lines 131-140:

```c
    ts = rpmtsCreate();
    vsflags = 0;

    /* Do not check digests, signatures or headers */
    vsflags |= _RPMVSF_NODIGESTS;
    vsflags |= _RPMVSF_NOSIGNATURES;
    vsflags |= RPMVSF_NOHDRCHK;
    (void) rpmtsSetVSFlags(ts, vsflags);

    rc = rpmReadPackageFile(ts, *fdi, "rpm2dir", h);
```

Other mentions of the label in the tree: `pyanaconda/ui/lib/storage.py:365` `ignore_oemdrv_disks()` (hides such disks from the destination list), a comment in `pyanaconda/startup_utils.py:387`, documentation.

## Qubes' own unattended path (R4.3.2 ISO, `boot/grub2/grub.cfg`)

```
menuentry 'Install Qubes OS R4.3.2' --class qubes --class gnu-linux --class gnu --class os {
    multiboot2 /images/pxeboot/xen.gz console=none
    module2 /images/pxeboot/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles quiet
    module2 /images/pxeboot/initrd.img
}
if search --set=oem -l QUBES_OEM; then
    menuentry 'OEM installation (with kickstart file)' --id qubes-oem {
        multiboot2 /images/pxeboot/xen.gz console=none
        module2 /images/pxeboot/vmlinuz inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles quiet inst.ks=hd:LABEL=QUBES_OEM
        module2 /images/pxeboot/initrd.img
    }
    set default="qubes-oem"
fi
```

`set default="1"` at the top makes "Test media and install Qubes OS R4.3.2" (same arguments plus `rd.live.check`) the menu default when no `QUBES_OEM` volume exists.

## How this queue removes upstream behaviour

```
From 8dcab0ad4c2b6e92125ba25ab02804f9879e80c8 Mon Sep 17 00:00:00 2001
From: =?UTF-8?q?Marek=20Marczykowski-G=C3=B3recki?=
 <marmarek@invisiblethingslab.com>
Date: Fri, 10 Feb 2023 22:19:57 +0100
Subject: [PATCH] Do not add resume= to the kernel cmdline

We don't support suspend to disk, at least at this stage. It isn't just
about hibernating dom0, it would need to handle all the other VMs too.
---
 pyanaconda/modules/storage/bootloader/base.py | 6 ------
 1 file changed, 6 deletions(-)

diff --git a/pyanaconda/modules/storage/bootloader/base.py b/pyanaconda/modules/storage/bootloader/base.py
index 49938acb9b..36236e0ac7 100644
--- a/pyanaconda/modules/storage/bootloader/base.py
+++ b/pyanaconda/modules/storage/bootloader/base.py
@@ -816,12 +816,6 @@ class BootLoader(object):
         swap_devices = storage.fsset.swap_devices
         dracut_devices.extend(swap_devices)
 
-        # Add resume= option to enable hibernation for x86 and arm.
-        # Choose the largest swap device for that.
-        if (blivet.arch.is_x86() or blivet.arch.is_arm()) and swap_devices:
-            resume_device = max(swap_devices, key=lambda x: x.size)
-            self.boot_args.add("resume=%s" % resume_device.fstab_spec)
-
         # Does /usr have its own device? If so, we need to tell dracut
         usr_device = storage.mountpoints.get("/usr")
         if usr_device:
--
```

Commits that add a patch say little in the outer message: 98e5609 "Do not leak installer-only boot options into the installed" / "Add 0042-...patch to the queue."; c1e96c1 "welcome: inform user that installation process is completely offline" / "Fixes QubesOS/qubes-issues#10213"; 2012546 "Apply /boot partition size increase to 2 GiB from upstream v43.44+" (no body).

## What the 12 Dec runs showed (tracker proof `proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/`)

R4.3.2 ISO's Xen, kernel and initrd booted in KVM with the "Install" entry's arguments (plus `console=hvc0`, without `quiet`), a 32 MiB FAT USB stick with `/ks.cfg` (a `%pre` that prints a marker) and an unsigned driver-update RPM (`Provides: installer-enhancement`, a systemd drop-in that prints a marker):

| Run | Driver-update marker | `%pre` marker | Installer |
|---|---|---|---|
| stock initrd, stick labelled OEMDRV | printed, uid 0 | printed, uid 0 | automated install |
| stock initrd, stick labelled NOTOEM | none | none | interactive |
| initrd with the two patched scripts, OEMDRV | none | none | interactive |
| same initrd, `inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV` | printed | printed | automated install |

Not run then: a `QUBES_OEM` boot, a full install, a rebuilt ISO, bare metal. The run script applied the patches with `rpmbuild -bp` and copied the two scripts from that source tree; it did not build an RPM, although the PR text says "taken from an `anaconda-dracut` RPM built from this branch".

## The header of the patch file as it is in the PR

```
From: faycalbaklouti <faycalbaklouti@users.noreply.github.com>
```

Our commit identity is `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The description says the driver-update RPMs are extracted "into the installer overlay and target system"; the runs showed the installer only (the code does install module and firmware packages into the target, `dracut/driver_updates.py` `extract_drivers`, but no run exercised that).
