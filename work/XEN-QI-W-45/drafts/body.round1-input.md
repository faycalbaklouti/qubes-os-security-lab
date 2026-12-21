### Qubes OS release

R4.3 (`kernel-qubes-vm` 6.18.68-1, `kernel-latest` 7.3.9-1, `kernel-612` 6.12.122-1) and R4.4 development, by reading the source. The first path below was also reproduced on R4.3.2 with the shipped VM kernel `6.18.64-1.qubes.fc41`.

### Brief summary

A compromised qube that provides a block device, such as sys-usb with a USB drive, controls its own backend state in XenStore and the shared block ring. If the user has attached a disk from that qube to a Linux qube, it can make the kernel of the qube using the disk hit a `BUG` and panic. A qube's own disks come from dom0, so only disks attached from other qubes are affected. I showed this on bare-metal Qubes OS 4.3.2 with two throwaway qubes. No security impact demonstrated: the effect is a crash of one qube.

### Steps to reproduce

The proof page has the full reproduction: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/linux__xen-blk__e2e-2026-12-12/README.md

It runs `scripts/gx-blk.sh blkfront1` and `blkfront2` in dom0, `qvm-block attach`, `xenstore-write` in the backend qube, and the test module `blkback_badrsp.ko`.

### Expected behavior

The qube using the disk keeps running, and the device can be detached.

### Actual behavior

The kernel of the qube using the disk hits a `BUG` in `xen-blkfront` and panics. On a mainline 7.4-rc6 build, the two paths below end in:

```
kernel BUG at drivers/block/xen-blkfront.c:1903!
kernel BUG at drivers/block/xen-blkfront.c:1083!
```

### Additional information

There are two paths, both in upstream Linux:

- The backend switches to Closing, then back to Connected. The frontend hits `BUG_ON(info->nr_rings)` in `negotiate_mq()`. I reproduced this on a mainline 7.4-rc6 build with the Qubes kernel config, and on the shipped `6.18.64-1.qubes.fc41`.
- The backend moves the ring's response index far ahead, then switches to Connected. The frontend hits `BUG_ON(info->gd != NULL)` in `xlvbd_alloc_gendisk()`. I reproduced this on the mainline build only.

Linux mainline v7.4 (87b69755cf, 20 Dec), linux-next 20261218 and stable 6.18.70 and 6.12.123 have no fix. On 12 Dec I posted `[RFC PATCH 0/2] xen-blkfront: survive a misbehaving backend` to linux-block and xen-devel (msg00904 to msg00906), not to the Xen security team. There has been no reply yet. With both patches the qube kept running, and detach and a new attach worked.

I don't know a workaround while the device is attached. Attaching block devices from untrusted qubes only to qubes that can afford to crash limits the effect.

This is narrower than #11329, which I closed. This issue covers only the crash of the qube using the disk.

Written with AI assistance: AI ran the tests and wrote the RFC patches, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.
