# xenvbd: the `sector-size` change under Driver Verifier

With Driver Verifier on, the same change of the sector size on a connected disk made the shipped xenvbd lose the disk's volume, and a later run stopped Windows with bugcheck 0x1A. This page holds that first test run of the bug, on a second machine. The main page, with the memory leak, the reference change and the scripts, is [the live sector-size page](../xenproject__xenvbd__live-sector-size-memory-leak/README.md).

## Result

A second qube provides a 128 MiB disk with 512-byte sectors and one GPT partition to a Windows 11 qube, which shows the partition as `D:`. The test then sets `sector-size` in the XenStore backend entry of that disk from 512 to 4096. In this run dom0 wrote the value. The runs on the main page write it from inside the qube that provides the disk.

| Arm | `xenvbd.sys` | After the change |
|---|---|---|
| 1 | shipped, version <version> | Windows reports the disk with 4096-byte sectors and partition style MBR in place of GPT. The volume is gone, and the system log has four disk errors (event 51). |
| 2 | shipped again, version <version> | Windows stops with bugcheck 0x1A and saves a memory dump. |

Arm 1, before and after the change:

```text
TARGET_DISK number=3 size=134217728 logicalSector=512 physSector=512 style=GPT
TARGET_DISK_VOL_FOUND=True
TARGET_DISK number=3 size=134217728 logicalSector=4096 physSector=4096 style=MBR
TARGET_DISK_VOL_FOUND=False
```

Arm 2, from the system log after the restart:

```text
The computer has rebooted from a bugcheck.  The bugcheck was: 0x0000001a (0x0000000000001233, 0x0000000000089073, 0x0000000000000001, 0x0000000000000000). A dump was saved in: C:\WINDOWS\MEMORY.DMP.
```

Microsoft's [page on bugcheck 0x1A](https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/bug-check-0x1a--memory-management) says that 0x1233 means a driver tried to map a physical page that wasn't locked. The second parameter is the number of that page. This fits the cause on the main page. For a segment that isn't aligned to the sector size, xenvbd maps the page through an MDL that it fills in itself. A page number taken from behind the end of the scatter-gather list therefore ends up in that mapping call. The bugcheck happened once and wasn't repeated on this machine.

## Environment

- Qubes OS 4.3.2 on real hardware, a different machine from the main page, with Xen 4.19.6 from `xen-hypervisor-4.19.6-7.fc41`.
- dom0 runs kernel `6.18.64-1.qubes.fc41` and `qubes-core-dom0-4.3.53-1.fc41`.
- KSM is off in dom0.
- The Windows qube runs Windows 11, version 10.0.26300.9457, with Qubes Windows Tools 4.3.0-1.
- Driver Verifier runs with the standard flags (0x001209bb) on the five PV drivers: xenbus, xeniface, xenvbd, xenvif and xennet.
- The shipped `xenvbd.sys` has version <version> and sha256 `ab8487bff3c339663aa872e67fe8095da8be33470ac5c8d76610951452286613`, the same file as on the main page.

## What this page leaves out

Between the two arms the run tested an earlier prototype change. That prototype isn't published and isn't the reference change of the main page, because it also changed how failed requests are retried. Its part of the log is left out, and so are tests of other drivers and programs in the same run. Lines in square brackets in the log say what was left out where. An internal test ID was also removed from the script names.

The main page adds two runs of the reference change with Driver Verifier on `xenvbd.sys`, which completed without a bugcheck. It also describes a bugcheck 0x139 in `xenbus.sys` that happened while Driver Verifier covered all five drivers.

## Files

- `driver-verifier-run.log`: the parts of the run log that belong to this test.
- `bugcheck-after-restart.log`: the system log of the Windows qube after the restart in arm 2.

Models used: finding and these runs by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.
Written with AI assistance.
