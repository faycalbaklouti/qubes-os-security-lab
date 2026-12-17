### Qubes OS release

Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 (xenvbd version <version>)

### Brief summary

A compromised qube can receive pages of a Windows qube's memory when the Windows qube writes to a block device from it. The compromised qube controls its own XenStore backend entry for the disk and only has to raise the sector size there while the disk is attached. This needs Qubes Windows Tools in the Windows qube and a block device attached from the compromised qube with `qvm-block`, for example a USB drive that sys-usb provides. I tested this with Windows 11: one 4 KiB write reached that qube as 32 KiB, and the seven extra pages held 20,495 bytes that the test hadn't written.

### Steps to reproduce

1. Install Qubes Windows Tools 4.3.0-1 in a Windows 11 qube, here `win11`. Create an app qube `storage` from `fedora-44-xfce`.
2. In `storage`, create a zero-filled image with `truncate -s 128M disk.img`. Make it a loop device with `sudo losetup -f --show disk.img`, which prints the device name.
3. In dom0, run `qvm-block attach win11 storage:<loop device>`.
4. Optionally, start a process in `win11` that keeps writing a marked buffer to C:, so that its pages can be recognised later.
5. In `win11`, open the new disk raw and unbuffered, write 512 bytes at offset 51200 and keep the handle open.
6. In dom0, `xl domid win11` prints the domain ID of `win11`. Then `xenstore-list /local/domain/$(xl domid storage)/backend/vbd/<that ID>` prints the device ID.
7. In `storage`, run `sudo xenstore-write backend/vbd/<win11 domain ID>/<device ID>/sector-size 4096`.
8. In `win11`, right after step 7, write 4096 bytes at offset 1 MiB through the same handle.
9. In `storage`, read `disk.img` at offsets 1 MiB and 8 MiB.

The programs for steps 4, 5, 8 and 9, and a script that runs all steps from dom0, are in the proof folder: PROOF_URL

### Expected behavior

The image holds the 512 bytes at offset 51200 and the 4096 bytes at 1 MiB, and nothing else.

### Actual behavior

The write in step 8 returns success, but the 4 KiB at offset 1 MiB stay zero. The image instead holds those 4096 bytes at 8 MiB, followed by seven more pages of the Windows qube's memory. In my run with the shipped driver, the scan of the image printed:

```text
REGION W1PAGE-unshifted(lba512=2048) off=0x100000 len=4096 nonzero=0 trigger_bytes=0 other_nonzero=0 victim_secret_hits=0
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=24591 trigger_bytes=4096 other_nonzero=20495 victim_secret_hits=64
  page+0x00000 nonzero=4096 trigger_bytes=4096 other_nonzero=0 victim_secret_hits=0
  page+0x01000 nonzero=4096 trigger_bytes=0 other_nonzero=4096 victim_secret_hits=64
    first_foreign_byte_at=+0x1000 hex=544553542d56494354494d2d5345435245542d3030303030343139343234302d696e2d616e6f746865722d70726f6365
    ascii=TEST-VICTIM-SECRET-000004194240-in-another-process-memory-01234\nTEST-VICTIM-SECRET-000004194241-
```

`trigger_bytes` are the bytes that the test wrote, and `other_nonzero` counts every other non-zero byte. `victim_secret_hits` counts 64-byte lines of the marked buffer from step 4. In this run the seven extra pages held 20,495 such other bytes, and one of them was a page of that buffer. What the extra pages held varied between runs.

### Additional information

Until a fixed driver ships, don't attach block devices from less trusted qubes to Windows qubes.

The bug is in xenvbd, the Windows PV storage driver. While a disk is attached, the driver re-reads the sector size on XenStore watch events, but Windows keeps sending requests in the old block size. The driver then walks past the scatter-gather list of a request and passes the pages that it finds there to the backend. The shipped driver is built from xenvbd commit `db1af4dede92`. Upstream master `df4cd2c55715` has the same code, which I read but didn't run.

The tests didn't show control over which pages leak. Reads take the same path, so by the code the compromised qube could also write into such pages, but no run showed that.

I reported the bug upstream at UPSTREAM_ARCHIVE_URL as a normal bug, because Xen's `SUPPORT.md` says that the Windows frontend trusts its backend. The proof folder also has the complete logs and a reference change that I built and tested.

<details><summary>Run log of the shipped driver up to the end of the write phase, as published in the proof folder</summary>

@@FOLD_A@@

Lines 14 and 15 of the log are left out here. They give `xenvbd.sys` and `xenbus.sys`, both with file version <version>, and their sha256 hashes. The log in the proof folder has them. In that log, each sample of unrelated guest memory in the scan output is replaced by a marker.

@@FOLD_B@@

</details>

Models used: finding by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, test build and test runs by Claude Fable 5.2, test setup by Claude Opus 5.5, status checks by GPT 6.3 Astra, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
Written with AI assistance.
