### Qubes OS release

Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 (xenvbd version <version>)

### Brief summary

A compromised qube that provides a block device to a Windows qube can receive unrelated data from the Windows qube's memory. The compromised qube controls its own XenStore backend entry for the disk, so it only has to raise the sector size there while the disk is attached. The bug affects Windows qubes that run xenvbd and use a block device from another qube, such as a USB drive from `sys-usb` attached with `qvm-block` or the Devices Widget. I tested this on Windows 11: one 4 KiB write reached the qube that provides the disk with seven extra pages of Windows memory, one of them from another process.

### Steps to reproduce

Use two throwaway qubes. The test sends parts of the Windows qube's memory to the other qube. The script in the proof folder also detaches every loop device in that qube and recreates the disk image there.

1. Install Qubes Windows Tools 4.3.0-1 in a Windows 11 qube, here `win11`. Create an app qube `storage` from `fedora-44-xfce`.
2. In `storage`, create a zero-filled image with `truncate -s 128M disk.img`. Make it a loop device with `sudo losetup -f --show disk.img`, which prints a path such as `/dev/loop0`.
3. Start `win11`. In dom0, attach the device with `qvm-block attach win11 storage:loop0`, using the name without `/dev/`.
4. In `win11`, optionally start a process that keeps writing a marked buffer to `C:`, so that you can recognize its pages later.
5. In `win11`, as an administrator, find the number of the new 128 MiB disk with `Get-Disk` (3 in my runs). Open `\\.\PhysicalDrive<number>` raw and unbuffered, write 512 bytes from a page-aligned buffer at offset 51200 and keep the handle open.
6. In dom0, get the domain ID of `win11` with `sudo xl domid win11`. Then get the device ID with `sudo xenstore-list /local/domain/$(sudo xl domid storage)/backend/vbd/<win11 domain ID>`.
7. In `storage`, raise the sector size with `sudo xenstore-write backend/vbd/<win11 domain ID>/<device ID>/sector-size 4096`.
8. In `win11`, a few seconds after step 7, write 4096 bytes of non-zero data from a page-aligned buffer at offset 1 MiB through the same handle.
9. In `storage`, run `sync`, then read 4 KiB of the image at offset 1 MiB and 32 KiB at offset 8 MiB.

The proof folder has the programs for steps 4, 5, 8 and 9, a script that runs steps 2 to 9 against an existing Windows qube, and the complete logs: PROOF_URL

### Expected behavior

The write in step 8 either puts its 4096 bytes at offset 1 MiB or fails, and the range at 8 MiB stays zero.

### Actual behavior

Step 8 reports success, but the range at offset 1 MiB stays zero. The image instead holds those 4096 bytes at 8 MiB, followed by seven more pages of the Windows qube's memory. In my run with the shipped driver, the scan of the image printed:

```text
REGION W1PAGE-unshifted(lba512=2048) off=0x100000 len=4096 nonzero=0 trigger_bytes=0 other_nonzero=0 victim_secret_hits=0
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=24591 trigger_bytes=4096 other_nonzero=20495 victim_secret_hits=64
  page+0x00000 nonzero=4096 trigger_bytes=4096 other_nonzero=0 victim_secret_hits=0
  page+0x01000 nonzero=4096 trigger_bytes=0 other_nonzero=4096 victim_secret_hits=64
```

`trigger_bytes` counts the bytes that the test wrote, and `other_nonzero` every other non-zero byte. `victim_secret_hits` counts the 64-byte lines of the marked buffer from step 4. The contents of the extra pages varied between runs.

### Additional information

Until a fixed driver ships, don't attach block devices from less trusted qubes to Windows qubes.

xenvbd [re-reads the sector size](https://xenbits.xen.org/gitweb/?p=pvdrivers/win/xenvbd.git;a=blob;f=src/xenvbd/frontend.c;hb=df4cd2c55715cbca1e8f5739e346830e5f09d297#l1863) of an attached disk on XenStore watch events without notifying Windows. After an increase, the driver reads page addresses past the end of the scatter-gather list for any request that Windows still sizes in the old block size. The compromised qube has no direct way to choose which pages it gets. In the same test, reads returned data from 8 times the requested offset, and the process from step 4 found no change to its buffer in any run.

Qubes OS builds the shipped driver from xenvbd commit `db1af4dede92`, which `qubes-vmm-xen-windows-pvdrivers` pins. I checked the affected functions at upstream commit `df4cd2c55715` but didn't run that version.

I reported the bug upstream at UPSTREAM_ARCHIVE_URL as a normal bug, because `SUPPORT.md` in the Xen tree says that the Windows frontend trusts its backend. The report describes a three-part fix. A test build with all three parts didn't leak in the same test. That build reads the sector size only when the disk connects.

<details><summary>Shipped driver: run log up to the end of the write phase</summary>

The bracketed line in the excerpt stands for two left-out lines. They report `xenvbd.sys` version <version> with sha256 `AB8487BFF3C339663AA872E67FE8095DA8BE33470AC5C8D76610951452286613` and `xenbus.sys` version <version> with sha256 `8ED6F6AF079225837B1328DCED3048864D2D656D8BA2E44690B63F915E5E0BFB`. Line 7 comes from dom0, which doesn't have the Qubes Windows Tools package: `win11` got the tools from the ISO in that package. The script also fills two regions of the image for the read test and runs three more writes than the steps above. Here and in the published log, a marker replaces each sample of unrelated guest memory in the scan output.

@@FOLD@@

</details>

Models used: finding by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, test programs and test setup by Claude Opus 5.5, reference change and test runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
Written with AI assistance.
