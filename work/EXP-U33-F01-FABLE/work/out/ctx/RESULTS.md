# Run results (this lane, bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off, Windows 11 10.0.26300, Driver Verifier off), 14 Dec 2026 19:16-19:46 UTC

All arms: a 128 MiB image in a second qube, attached to the Windows qube with qvm-block at 512-byte sectors; a second process in Windows keeps writing a marked 256 MiB buffer to C: (the "other process"); the test program writes raw to the attached disk (4 KiB at 1 MiB, 512 B from a buffer offset 0xE00, 512 B, 16 KiB), then reads. In the arms marked "change", root in the storage qube runs `xenstore-write backend/vbd/<domid>/<devid>/sector-size 4096` after the first write.

| Arm | xenvbd.sys | sector-size change | The 4 KiB write, as seen in the backend image | The 512 B write | Reads |
|---|---|---|---|---|---|
| control | <public-ip> as shipped in QWT 4.3.0-1 (sha256 ab8487bf...) | no | 4096 bytes at 1 MiB, 0 other bytes | 512 bytes at the right offset, 0 other | zeros, right offsets |
| stock | <public-ip> as shipped | 512 to 4096 | at 8 MiB (8x), 32 KiB long: the 4096 written bytes plus 20,495 other bytes, 64 lines (4 KiB) of them from the other process's buffer | at 8x the offset: 3,584 other bytes, 56 lines of the other process | the storage qube's data from 8x the offsets |
| base | 9.1.0.300, unmodified rebuild of db1af4dede92 | 512 to 4096 | at 8 MiB: 18,482 other bytes, 64 lines of the other process | 3,584 other bytes, 56 lines | as stock |
| ref | 9.1.0.301, reference change (length check, connect-only sector sizes, SG bound) | 512 to 4096 (XenStore shows 4096) | 4096 bytes at 1 MiB, 0 other bytes; all four writes succeed | right offset, 0 other | zeros, right offsets |
| ref, regression | 9.1.0.301 | disks created with 4096-byte and with 512-byte sectors | Windows reports 4096 and 512; write and read-back match in Windows and in the backend image; C: and qrexec work | | |
| reverted | <public-ip> as shipped, restored | 512 to 4096 | at 8 MiB: 12,389 other bytes, no lines of the other process | 1,583 other bytes | as stock |
| ab | 9.1.0.302, length check and SG bound only | 512 to 4096 | every write and read after the change fails with Windows error 1; nothing reaches the backend | | |
| b | 9.1.0.303, SG bound only | 512 to 4096 | nothing reaches the backend at either offset; the 4 KiB write and the two 512 B writes each fail with Windows error 1117 after about 25 seconds and a disk event 153 (retried); later Windows had re-read the geometry: the 16 KiB write succeeded and landed complete at the right offset, a 512 B read failed with error 87 | | zeros from the right offset for the 4 KiB read |

| resize, stock | <public-ip> as shipped | none; the image grows from 64 to 96 MiB while attached | XenStore `sectors` goes from 131072 to 196608, Windows reports 100663296 bytes after a storage rescan, a 4 KiB write at 80 MiB reads back the same in Windows and in the image | | |
| resize, ref | 9.1.0.301 | none; same resize | the same results as with the shipped driver | | |

In the stock, base and reverted arms the 16 KiB write failed with Windows error 1117; every other write reported success. The other process's own check of its buffer stayed at corrupted_lines=0 in every arm.

Earlier independent runs: the verification lane's run on the same host (stock: 22,594 other bytes in the 32 KiB, 256 lines = 16 KiB of the other process; reverted: 2,328) and the first lane's run on another host with Driver Verifier on (bugcheck 0x1a in the reverted arm).

Not run: upstream master df4cd2c55715 (read only: the same code in the four places).
