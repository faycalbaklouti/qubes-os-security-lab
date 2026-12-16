# Arch qubes build libxenvchan without patches 0602 and 0630

Found while revising QubesOS/qubes-vmm-xen#224 (16 Dec 2026), by reading the packaging. Not reproduced in an Arch qube, no user report, no security impact: it stays in the tracker.

## What

`archlinux/PKGBUILD.in` applies only the VM-relevant patches in its `_patches` list. It lists neither 0602, which makes libvchan use xengntshr_unshare(), nor 0630, the #224 fix. So an Arch qube gets this package's libxenvchan with the upstream server-init cleanup. On an event-channel or first-page failure, `libxenvchan_close()` unmaps ring buffers that were never set and frees an unset `xs_path`.

## Who would be affected

An Arch qube whose qrexec agent acts as a vchan server and can't set it up (no grant pages or event channels left). Fedora and Debian qubes use their distribution's libxenvchan, which has the same upstream code.

## How to see it

    grep -n -A12 '_patches=' archlinux/PKGBUILD.in

lists neither 0602 nor 0630.

## What a fix would do

Add 0602 and 0630 to `_patches` (0630's cleanup hunk applies only on top of 0602), or get the fix into upstream Xen so that every distribution has it. Upstream master (15 Dec 2026) still has the bug.

Written with AI assistance: an AI model wrote this note from the packaging files, and no person checked it by hand.
