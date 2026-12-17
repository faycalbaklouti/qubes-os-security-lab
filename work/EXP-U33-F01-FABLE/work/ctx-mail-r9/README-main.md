# xenvbd: a block backend can read Windows guest memory by raising `sector-size` on a connected disk

When the backend of a connected disk raises the disk's sector size in XenStore, the Windows PV storage driver xenvbd sends it pages of guest memory that Windows never wrote to that disk. In Qubes OS the backend of an attached block device runs in the qube that provides the device. So a compromised qube of that kind receives memory of the Windows qube that uses the disk. Examples are sys-usb with a USB drive and an app qube that exports a disk image.

This page holds the test runs behind the bug report to the xenvbd maintainers and the Qubes OS issue. It shows the shipped driver, an unmodified rebuild, a reference change with two partial versions of it, the checks that normal use still works, and the scripts to repeat the test.

You are affected if a Windows qube runs xenvbd, the storage driver that Qubes Windows Tools installs, and you attach a block device from another qube to it with `qvm-block attach` or the Devices Widget. The Windows qube's own volumes have their backend in dom0. Until a fixed driver ships, don't attach block devices from less trusted qubes to Windows qubes.

## Result

Each run attaches a 128 MiB image from a second qube to a Windows 11 qube, as a disk with 512-byte sectors. The image is zero apart from two 1 MiB regions at 20 and 24 MiB, which hold marked data for the read test. The logs call the two qubes `storage` and `win11`. A test program in Windows opens the disk unbuffered and writes 512 bytes at offset 51200. Through the same handle it then writes 4 KiB at offset 1 MiB, followed by three more writes. A separate process then opens the disk for two reads. Before the 4 KiB write, the runs marked "yes" change the sector size as root inside the storage qube:

```sh
xenstore-write backend/vbd/<windows domid>/<devid>/sector-size 4096
```

| Run | `xenvbd.sys` | Sector size changed | Where the 4 KiB write landed | Bytes in the image that the test didn't write | Log |
|---|---|---|---|---|---|
| 1 | shipped, version <version> | no | 4096 bytes at 1 MiB | none | [01](logs/01-control.log) |
| 2 | shipped, version <version> | yes | 32 KiB at 8 MiB | 20,495 in the seven extra pages, one of them a page of another process's buffer | [02](logs/02-shipped-driver.log) |
| 3 | unmodified rebuild, 9.1.0.300 | yes | 32 KiB at 8 MiB | 18,482 in the seven extra pages, one of them a page of another process's buffer | [03](logs/03-unmodified-rebuild.log) |
| 4 | reference change, 9.1.0.301 | yes | 4096 bytes at 1 MiB | none | [04](logs/04-reference-build.log) |
| 5 | shipped again, version <version> | yes | 32 KiB at 8 MiB | 12,389 in the seven extra pages | [06](logs/06-shipped-driver-again.log) |

The decisive lines of run 2:

```text
WRITE tag=W1PAGE lba512=2048 len=4096 bufoff=0x0 ok=True written=4096 err=0
REGION W1PAGE-unshifted(lba512=2048) off=0x100000 len=4096 nonzero=0 trigger_bytes=0 other_nonzero=0 victim_secret_hits=0
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=24591 trigger_bytes=4096 other_nonzero=20495 victim_secret_hits=64
  page+0x01000 nonzero=4096 trigger_bytes=0 other_nonzero=4096 victim_secret_hits=64
```

And of run 4:

```text
WRITE tag=W1PAGE lba512=2048 len=4096 bufoff=0x0 ok=True written=4096 err=0
REGION W1PAGE-unshifted(lba512=2048) off=0x100000 len=4096 nonzero=4096 trigger_bytes=4096 other_nonzero=0 victim_secret_hits=0
REGION W1PAGE-shifted-x8(lba512=2048) off=0x800000 len=32768 nonzero=0 trigger_bytes=0 other_nonzero=0 victim_secret_hits=0
```

The scan checks, for each write of the test, the range where the write belongs and the range at 8 times its offset. `trigger_bytes` counts the bytes of the test's own marked data. That can be more than one request wrote: in run 2, a 512-byte write left 4096 such bytes in the range at 8 times its offset (lines 82 and 129 of [02](logs/02-shipped-driver.log)). `other_nonzero` counts every other non-zero byte in the range, so it is a lower bound for the memory that leaked. `victim_secret_hits` counts 64-byte lines of a marked 256 MiB buffer that a second Windows process keeps writing to C:. The test starts that process only so that I can recognize a leaked page. What the extra pages held varied between runs.

With the shipped driver Windows reported the 4 KiB write as successful. A 512-byte write from the end of a page leaked as well (3,584 other bytes in run 2). Reads returned data of the storage qube from 8 times the requested offset, and a 16 KiB write failed with Windows error 1117. The second process checked its buffer after every pass and found it unchanged in every run.

## Why it happens

While the disk is active, the backend watch thread `FrontendBackend()` calls `FrontendReadDiskInfo()` on watch events. That function reads `sector-size` again and recomputes the sector shift. xenvbd doesn't notify StorPort of the change. The next capacity request returns the new size, but Windows still sized the 4 KiB write in 512-byte blocks, as its position and size in the image show. `TargetReadWrite()` checks a request against the size of the disk but not against its data buffer. `BlkifRingPrepareReadWrite()` then turns the 8 blocks of a 4 KiB write into 8 << 3 = 64 blkif sectors, while the scatter-gather list describes one page. `AdapterGetNextSGEntry()` checks its index only with `ASSERT3U`, so a release build walks past the last entry and takes page numbers from the memory behind the list. For a write, the driver grants those pages to the backend or copies them into a bounce page for it. For a read, the code grants them writable or copies the backend's data into them afterwards. No run showed that happening.

The code is at these lines of upstream master `df4cd2c55715`, and the build in Qubes Windows Tools 4.3.0-1 has the same code:

```text
src/xenvbd/frontend.c:1863-1869   FrontendBackend()
src/xenvbd/target.c:232-239       TargetReadWrite()
src/xenvbd/ring.c:847-849         BlkifRingPrepareReadWrite()
src/xenvbd/ring.c:738-822         BlkifRingPrepareSegment()
src/xenvbd/ring.c:1067-1068       __BlkifRingPrepareSrb()
src/xenvbd/ring.c:1273-1277       __BlkifRingCompleteResponse()
src/xenvbd/adapter.c:1675         AdapterGetNextSGEntry()
```

## The reference change

The reference change has three parts:

1. Read the two sector sizes only while connecting, and keep reading the disk size (`sectors`) on watch events so that online resize still works.
2. In `TargetReadWrite()`, fail a read or write as an invalid request when its blocks, at the current sector size, need more bytes than its data buffer has.
3. In `AdapterGetNextSGEntry()`, return failure in release builds too when the index reaches the end of the list, so that the segment fails.

Two more builds leave parts out, to show what each part is for:

| Build | Parts | Result after the sector size change | Log |
|---|---|---|---|
| 9.1.0.301 | 1, 2, 3 | The driver ignores the new value. Every write and read completes at once, at the right offset. | [04](logs/04-reference-build.log) |
| 9.1.0.302 | 2, 3 | Every write and read after the change fails at once with Windows error 1. | [07](logs/07-length-check-and-sg-bound.log) |
| 9.1.0.303 | 3 | The first three writes retry for about 25 seconds each and then fail with error 1117, because a failed prepare is reported as busy. After that the 16 KiB write lands at the right offset and a 512-byte read fails with error 87, which fits Windows having switched to 4096-byte blocks. | [08](logs/08-sg-bound-only.log) |

With the reference change, complete or partial, the scan found no bytes that the test hadn't written in the ranges it checks, and no line of the marked buffer anywhere in the image.

The change is in [reference-change.diff](reference-change.diff). It has no Signed-off-by and isn't a patch submission. It documents the build that the logs belong to. Applied to `db1af4dede92` it gives exactly the five source files whose hashes [build.log](logs/build.log) lists for 9.1.0.301. Build 9.1.0.302 is that change without part 1, and 9.1.0.303 is it without parts 1 and 2, as their source hashes show.

Part 1 of the test build reads the sizes whenever the frontend is in `XENVBD_PREPARED`, and the frontend passes through that state again after suspend and resume and on each return from D3 to D0. A reconnect would therefore still take a new size. Reading the sizes once for the lifetime of the frontend would close that, as upstream commit `ff333379afaa` does for the 0x80/0x83 inquiry pages. That variant wasn't built.

## Checks that normal use still works with 9.1.0.301

| Check | Result | Log |
|---|---|---|
| A disk that starts with 4096-byte sectors | Windows reports 4096. A 4 KiB write reads back the same in Windows and in the image. | [05](logs/05-reference-build-other-disks.log) |
| A disk that starts with 512-byte sectors | Windows reports 512. A 4 KiB write reads back the same in Windows and in the image. | [05](logs/05-reference-build-other-disks.log) |
| The system disk and qrexec | A file on C: is written and read back through `qvm-run`. | [05](logs/05-reference-build-other-disks.log) |
| Online resize from 64 to 96 MiB | After a rescan (`Update-HostStorageCache`), Windows sees the new size, and a 4 KiB write beyond the old end reads back the same in Windows and in the image. The shipped driver gives the same result in [09](logs/09-resize-shipped-driver.log). | [10](logs/10-resize-reference-build.log) |
| The test of run 4 with Driver Verifier (standard flags) on `xenvbd.sys` | Same result as run 4, in two runs, without a bugcheck. | [11](logs/11-reference-build-driver-verifier-run-1.log), [12](logs/12-reference-build-driver-verifier-run-2.log) |

Log 11 was meant for the shipped driver, which is why its header says `tag=stock-verifier-attack`. The step that should have put the shipped driver back timed out, so 9.1.0.301 was still installed, as the `DRIVER` line and the state after the run ([11b](logs/11b-state-after-run-1.log)) show. The bugcheck record in 11b is from the earlier boot described below. Log 12 and [12b](logs/12b-state-after-run-2.log) are the same test after 9.1.0.301 was installed again.

Driver Verifier was first turned on for all five PV drivers (xenbus, xeniface, xenvbd, xenvif and xennet), with 9.1.0.301 installed. The Windows qube then stopped answering twice, a few minutes after each start and before the test ran. On the next start Windows logged bugcheck 0x139, a corrupted list entry, for the second of these. In the saved minidump the fault address is in the xenbus driver. The other driver addresses among the saved stack words are in xenbus and xeniface, and none is in xenvbd ([13](logs/13-bugcheck-0x139-in-xenbus.txt)). I didn't look into it further, so the two runs above use Driver Verifier on `xenvbd.sys` only.

## Environment

- Qubes OS 4.3.2 on real hardware, with Xen 4.19.6 from `xen-hypervisor-4.19.6-7.fc41`.
- dom0 runs kernel `6.18.66-2.qubes.fc41` and `qubes-core-dom0-4.3.53-1.fc41`.
- KSM is off in dom0 (`/sys/kernel/mm/ksm/run` is 0).
- The Windows qube runs 64-bit Windows 11, version 10.0.26300.9457, as an HVM with 4 vCPUs and 4 GiB.
- Qubes Windows Tools 4.3.0-1 is installed in it. Its storage driver has version <version> and sha256 `ab8487bff3c339663aa872e67fe8095da8be33470ac5c8d76610951452286613`. That is the file from the official `qubes-windows-tools-4.3.0-1.fc41` package, which Qubes builds from xenvbd commit `db1af4dede92`. The tools were installed in the Windows qube from that package's ISO. The package isn't installed in this dom0, so the logs print `package qubes-windows-tools is not installed`.
- Driver Verifier is off except in the runs that say otherwise.
- The storage qube is an app qube based on `fedora-44-xfce`, without a net qube. Its image is a loop device, attached with `qvm-block`.
- The test builds come from the same commit, built with the EWDK and the Qubes builder script, as versions 9.1.0.300 (no change), 9.1.0.301, 9.1.0.302 and 9.1.0.303. Each compiled without warnings ([build.log](logs/build.log)).
- The test machine is shared, so the logs name the two qubes by role and call the host `test-host`.

Only `xenvbd.sys` was exchanged, inside the Windows qube. Each build was signed there with a local test certificate and copied over the installed file, followed by a restart of the qube. [driver-installs.log](logs/driver-installs.log) has the file hashes before and after every exchange, and the Driver Verifier changes. The shipped file was put back at the end, with Driver Verifier off.

## Repeat it

You need a Windows qube with Qubes Windows Tools. Use throwaway qubes for every run. The script detaches every loop device in the storage qube and recreates the disk image there. After the sector size change, the Windows qube sends parts of its memory to the storage qube. The script expects the `poc/` folder next to it. In dom0, put that folder and the files of `harness/` into one folder and run the script as root, because it calls `xl` and the XenStore tools:

```sh
sudo WIN_QUBE=<windows qube> STORAGE_QUBE=<app qube> bash run_attack.sh test yes write,read
```

The script creates the storage qube from `fedora-44-xfce` if it doesn't exist, creates the image in it, attaches it and starts the two programs in Windows. It changes the sector size from inside the storage qube and prints the `REGION` lines shown above at the end, also into `logs/run-test.log`. With `no` in place of `yes` it leaves the sector size alone and does everything else the same way.

## Earlier runs

Two earlier test runs found the same behaviour.

- On the same machine and in the same boot, the shipped driver turned the 4 KiB write into 32 KiB with 22,594 other bytes. Four of the seven extra pages (16 KiB) came from the buffer of the other process. A second run carried 2,328 other bytes. The logs are in [earlier-run/](earlier-run/).
- On a second machine with Driver Verifier on, the shipped driver lost the disk's volume after the change, and a later run stopped Windows with bugcheck 0x1A. See [the Driver Verifier page](../xenproject__xenvbd__sector-size-and-sg-bounds/README.md).

## Not covered

- Upstream master `df4cd2c55715` has the same code in the places listed above. It was read, not built or run.
- Only 64-bit Windows 11 and the release in Qubes Windows Tools 4.3.0-1 were tested, without suspend and resume.
- The backend can't choose which pages it gets. In these runs they included pages that another process had just written to disk.
- No run showed the backend changing guest memory through the read path.

## Files

- `logs/`: one file per run, as the scripts printed it, plus the builds and the driver exchanges. In the scan output of the shipped and unmodified drivers, each sample of unrelated guest memory is replaced by `[left out: sample of unrelated guest memory]`. The counts and the marked test data are unchanged.
- `poc/`: the image generator, the two Windows programs, the XenStore write and the image scanner.
- `harness/`: the scripts that run a test, the disk, resize and Driver Verifier checks, the driver exchange and the minidump reader.
- `reference-change.diff`: the change built as 9.1.0.301.
- `earlier-run/`: three logs of the earlier run on the same machine, with the same replacement.

Models used: finding by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, test programs by Claude Opus 5.5, reference change and test runs by Claude Fable 5.2, test setup by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
Written with AI assistance.
