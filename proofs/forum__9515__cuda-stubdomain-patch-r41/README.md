# The stubdomain patch the CUDA passthrough guide points to stops every HVM from starting on Qubes OS 4.3.2

The first step of the forum guide "NVIDIA GPU passthrough into Linux HVMs for CUDA applications" ([topic 9515](https://forum.qubes-os.org/t/9515)) breaks Qubes OS 4.3.2. Readers who follow it can't start any HVM afterwards, including sys-net and sys-usb. The step sends them to steps 1 to 3 of the Qubes-Community `windows-gaming-hvm` page, including "patch the stubdom-linux-rootfs.gz file". The R4.1 instructions unpack the stubdomain root filesystem from xen-hvm-stubdom-linux and add a line to `init` that reads the qube's name from xenstore. They then repack the archive and overwrite the packaged file without a backup. On 4.3.2 a stubdomain isn't allowed to read that key, and `init` stops at the first error, so the stubdomain kernel panics before QEMU starts. The inserted line runs for every HVM, not only the GPU qube.

The patch is no longer needed. It worked around the 3.5 GB RAM limit of GPU qubes, [qubes-issues#4321](https://github.com/QubesOS/qubes-issues/issues/4321), which Qubes OS fixed on the Xen side and closed in January 2024. The guide's Qubes-Community link now returns 404, so fewer readers find the patch. Neither the forum's gaming guide ([topic 19000](https://forum.qubes-os.org/t/19000)) nor its source article still carries the patch.

This is a reliability problem the reader causes with a documented step, not a security issue. Qubes OS doesn't count a denial of service as one, and no attacker is involved. Nobody posted to the forum.

## What was shown

The test applied the Qubes-Community patch as written. `stubdom-r41-snippet.sh` contains the inserted text from the page's repository history. The table quotes the report written on 13 December 2026 from the run logs. Two rows name the surviving output file that holds their result, and the other output files are lost (see Records).

| Step | Result |
|---|---|
| Patch insertion point in the shipped `init` (xen-hvm-stubdom-linux 4.3.4) | present, so the patch applies as written |
| `rpm -V xen-hvm-stubdom-linux` after the patch | `SM5....T.  /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs`, exit 1 |
| Start an HVM named `gpu_test` (the naming rule of the patch) | `Start failed: internal error: libxenlight failed to create new domain` (`start-gpu_test.out`) |
| The stubdomain console of that start | `+ vm_name=`, then `Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000100` |
| Start an HVM with another name (`test-hvm`) | the same failure |
| xenstore permissions of the name key of a running HVM (sys-net, domid 1, stubdomain domid 2) | `name = "sys-net" ... (n0,r1)`: only dom0 and the qube itself may read it |
| Put the packaged file back | `rpm -V` exit 0; the next HVM start got past the stubdomain again (QEMU started) |
| That next start, with the QEMU option set per qube (below) | the qube never answered: `Cannot connect to qrexec agent for 600 seconds` (`start-test-hvm.out`) |

Restarting sys-net and sys-usb with the patch would have cut the lab's network, so neither was restarted. Both use the same stubdomain `init`.

A per-qube route to the same QEMU option doesn't work either. On the stock root filesystem, the `qemu-extra-args` feature of core-admin passed the option to QEMU, but the 3,700 MB test HVM printed nothing. Its guest console stayed empty from the boot at 16:47:47 until the kill at 16:53:04, while its CPU time kept rising (`hang-evidence.txt`). The likely reason: on 4.3 Xen itself lays out the guest RAM, since qubes-vmm-xen commit `38be433` ("Fix guest memory corruption caused by hvmloader"), and forcing the QEMU value fights that. The memory-map comparison that would have shown it was cancelled (see Not tested). No GPU was available, so the original large-BAR case wasn't tested.

## Setup

Qubes OS 4.3.2 in a KVM virtual machine, KSM on at the host. dom0 with xen-hvm-stubdom-linux 4.3.4, Xen 4.19.6 and qubes-core-dom0 4.3.53. The test HVMs were fresh qubes from fedora-44-xfce in HVM mode with no net qube. The first run's HVM starts failed because the lab couldn't provide 4,000 MB of RAM. Its patch steps and `rpm -V` results remain valid. The second run repeated everything with 3,700 MB. No result depends on timing or memory accounting, so KSM doesn't affect it.

The files omit the lab prefix from `gpu_test` and `test-hvm` and replace lab host names and addresses with placeholders.

## How to reproduce

Don't do this on a system you need. With the patched file in place no HVM starts, including sys-net and sys-usb, and reinstalling the package needs a working network qube.

1. Back up `/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs`.
2. Apply the R4.1 section of the Qubes-Community page as written. Part a of `t4b-stubdom-rerun.sh` holds the exact commands.
3. Start any HVM. Expect the start to fail with `libxenlight failed to create new domain`, and the stubdomain console log of the qube to end with a kernel panic that says `Attempted to kill init`.
4. Put the backup back. `rpm -V xen-hvm-stubdom-linux` prints nothing, and HVMs start.

## Check your own system

In dom0, run `rpm -V xen-hvm-stubdom-linux`. Any output line for the stubdomain root filesystem means the file was changed. This patch is the likely cause when HVMs such as sys-net, sys-usb or a Windows qube fail with "libxenlight failed to create new domain". The stubdomain console log of the qube, under `/var/log/xen/console/`, then ends with "Attempted to kill init".

To undo it, put the packaged file back from your backup with `sudo cp -a <backup> /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs`. Without a backup, remove the inserted lines from the `init` in the directory the page had you unpack into, repack with the same commands, and move the file back. Reinstalling the package with `qubes-dom0-update` needs a working network qube, which an HVM sys-net no longer is at that point.

## History

[QubesOS/qubes-vmm-xen-stubdom-linux#44](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/44) ("qemu: fix TOLUD for PCI passthrough", 2022) fixed the RAM limit inside the stubdomain for R4.1. qubes-vmm-xen commit `38be433` of 2023-12-27 replaced it on the Xen side. The stubdomain patch was removed in commit `4eba554` of 2024-01-21. [qubes-issues#4321](https://github.com/QubesOS/qubes-issues/issues/4321) has been closed as completed since 2024-01-09.

## Not tested

- A real GPU, so the large-BAR case the patch was written for.
- sys-net and sys-usb started with the patched file (see above).
- A root-level comparison of the guest memory map with and without `qemu-extra-args`. The hang led to its cancellation. The unrun script is `t4c-e820.sh`.
- The recovery without a backup. The lab restored the packaged file from its own backup copy.
- Bare metal, and a dom0 with the newest `security-testing` packages.

## Records

| File | What it is |
|---|---|
| `t4-stubdom.sh` | First run: the patch applied, `rpm -V` before, after and after the restore, two HVM starts (they failed on memory at 4,000 MB), the `qemu-extra-args` probe, and part c, the libvirt XML for the PCI options of guides 9515 and 19000 |
| `t4b-stubdom-rerun.sh` | Second run with 3,700 MB HVMs: the patch applied, two HVM starts, the restore, and the `qemu-extra-args` probe |
| `t4c-e820.sh` | The cancelled memory-map comparison |
| `stubdom-r41-snippet.sh` | The lines the community page inserts into the stubdomain `init` |
| `start-gpu_test.out` | `qvm-start` output for `gpu_test` with the patched file |
| `start-test-hvm.out` | `qvm-start` output for the last `test-hvm` start, with `qemu-extra-args`. Each start overwrote the previous output. |
| `hang-evidence.txt` | The `xl list` readings of the hung HVM before the kill |

Both run logs and the stubdomain and guest console logs are missing. The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December. The results above come from the report written on 13 December from those logs, which this tracker keeps in its [mirror of the working data of the lab](../../work/README.md). The steps under "How to reproduce" give the expected output on any Qubes OS 4.3.2 system.

Models used: finding and lab reproduction by Claude Opus 5.5, no independent verification, text of this page by Claude Fable 5.1.

Written with AI assistance.
