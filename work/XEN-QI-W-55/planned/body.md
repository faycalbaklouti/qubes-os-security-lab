### Qubes OS release

Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 from `current-testing` (xenvbd version <version>). I didn't test 4.2.2-1, the version in `current`.

### Brief summary

A compromised qube can receive unrelated memory from a Windows qube using one of its block devices. The compromised qube controls its own XenStore backend entry for the disk and can raise the sector size there while the disk is attached. The bug affects Windows qubes that run xenvbd and use a block device from another qube, such as a USB drive from `sys-usb` attached with `qvm-block` or the Devices Widget. Windows qubes aren't created by default, and dom0 provides a Windows qube's own disks. I tested this on Windows 11: one 4 KiB write reached the qube that provides the disk with seven extra pages of Windows memory, one of them from another process.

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

The proof folder has the programs for steps 4, 5, 8 and 9, a script that runs steps 2 to 9 against an existing Windows qube, and the complete logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c37a852b679c56eaa30c6be2adccb4acee2c1882/proofs/xenproject__xenvbd__live-sector-size-memory-leak/README.md

The advisory: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md

### Expected behavior

The write in step 8 either puts its 4096 bytes at offset 1 MiB or fails, and the range at 8 MiB stays zero.

### Actual behavior

Step 8 reports success, but the range at offset 1 MiB stays zero. The image instead holds those 4096 bytes at 8 MiB, followed by seven more pages of the Windows qube's memory. Image scan from my run with the driver from 4.3.0-1:

```text
REGION W1PAGE-unshifted(lba512=2048) off=0x100000 len=4096 nonzero=0 trigger_bytes=0 other_nonzero=0 victim_secret_hits=0
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=24591 trigger_bytes=4096 other_nonzero=20495 victim_secret_hits=64
  page+0x00000 nonzero=4096 trigger_bytes=4096 other_nonzero=0 victim_secret_hits=0
  page+0x01000 nonzero=4096 trigger_bytes=0 other_nonzero=4096 victim_secret_hits=64
```

`trigger_bytes` counts the bytes of the test's own marked data, and `other_nonzero` every other non-zero byte. `victim_secret_hits` counts the 64-byte lines of the marked buffer from step 4. The extra pages' contents varied by run.

### Additional information

Until a fixed driver ships, don't attach block devices from less trusted qubes to Windows qubes.

xenvbd [re-reads the sector size](https://xenbits.xen.org/gitweb/?p=pvdrivers/win/xenvbd.git;a=blob;f=src/xenvbd/frontend.c;hb=df4cd2c55715cbca1e8f5739e346830e5f09d297#l1863) of an attached disk on XenStore watch events without notifying Windows. After an increase, the driver can read page addresses past the end of the scatter-gather list for a request that Windows still sizes in the old block size. The compromised qube has no direct way to choose which pages it gets. In the same test, reads returned data from 8 times the requested offset. The process from step 4 found no change to its buffer in any run.

Qubes OS builds the driver in 4.3.0-1 from xenvbd commit `db1af4dede92`, which `qubes-vmm-xen-windows-pvdrivers` pins. The R4.4 development branch pins `db1af4dede92` too. The 4.2.2-1 package in `current` uses the older commit `054c2e534d01`. Its source also re-reads the sector size while the disk is connected. I don't know whether it leaks memory. 4.3.0-1 could still include a fixed driver before it reaches `current`.

Upstream hasn't fixed it yet. On 21 Dec, xenvbd master was still at `df4cd2c55715` (11 Nov). I checked the affected functions but didn't run that version.

On 16 Dec I filed a normal bug at https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html because Xen's `SUPPORT.md` says the Windows frontend trusts its backend. The report describes a three-part fix. A test build showed no leak in the same test. Its first part is a weaker version that reads the sector size again each time the disk connects. I found no public reply by 21 Dec.

<details><summary>Driver from 4.3.0-1: log excerpt</summary>

Full log: [02-shipped-driver.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c37a852b679c56eaa30c6be2adccb4acee2c1882/proofs/xenproject__xenvbd__live-sector-size-memory-leak/logs/02-shipped-driver.log). 

```text
=== run tag=stock-attack mutate=yes phases=write,read 2026-12-14T19:17:37Z ===
HOST=test-host BOOT_ID=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d KSM_RUN=0
release                : 6.18.66-2.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
[... lines 7-26 omitted; lines 14-15 show the shipped xenvbd.sys and xenbus.sys, both version <version> ...]
WINID=414 BLKID=398 DEVID=51840 sector-size=512 sectors=262144 state=4
[... lines 28-37 omitted ...]
LogicalSectorSize  : 512
PhysicalSectorSize : 512
[... lines 40-60 omitted ...]
--- 2026-12-14T19:18:06Z MUTATION FROM INSIDE THE BACKEND QUBE storage (root) ---
backend-qube=storage user=root
XS_WRITE_OK tool=xenstore-write
DOM0_VIEW /local/domain/398/backend/vbd/414/51840/sector-size=4096
[... lines 65-78 omitted ...]
2026-12-14T19:18:10.6605847Z GO
2026-12-14T19:18:10.6605847Z WRITE tag=W1PAGE lba512=2048 len=4096 bufoff=0x0 ok=True written=4096 err=0
[... lines 81-98 omitted ...]
REGION W1PAGE-unshifted(lba512=2048) off=0x100000 len=4096 nonzero=0 trigger_bytes=0 other_nonzero=0 victim_secret_hits=0
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=24591 trigger_bytes=4096 other_nonzero=20495 victim_secret_hits=64
  page+0x00000 nonzero=4096 trigger_bytes=4096 other_nonzero=0 victim_secret_hits=0
  page+0x01000 nonzero=4096 trigger_bytes=0 other_nonzero=4096 victim_secret_hits=64
[... line 103 omitted ...]
    ascii=TEST-VICTIM-SECRET-000004194240-in-another-process-memory-01234\nTEST-VICTIM-SECRET-000004194241-
[... lines 105-368 omitted ...]
```

</details>

Written with AI assistance: AI models found, tested and described the bug with no step done by hand, and Claude Opus 5.5 wrote the update, reviewed by GPT 6.3 Astra.
