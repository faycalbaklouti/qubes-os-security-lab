# CUDA passthrough guide: the stubdomain patch it sends readers to stops every HVM from starting on Qubes OS 4.3.2

> **tracker-only: forum guide, the user decides whether to post.** Guide: "NVIDIA GPU passthrough into Linux HVMs for CUDA applications" (forum topic 9515, 13,349 views on 13 Dec 2026). Its first step says to follow the Qubes-Community `windows-gaming-hvm` guide steps 1-3 and "patch the stubdom-linux-rootfs.gz file". Kind: reliability, no security impact. Proposed severity: LOW. The link in the guide now returns 404, which limits how many readers still find the patch.

**What a normal user should know:** The patch is no longer needed, and on 4.3.2 it breaks things. Its R4.1 version inserts a line into the stubdomain's `init` that reads the qube's name from xenstore. A stubdomain is not allowed to read that key, and `init` runs with `set -e`, so the stubdomain's kernel panics before QEMU starts. That line runs for every HVM, not just the GPU qube. With the patched file in place, no HVM starts. On a default install that includes sys-net and sys-usb, which are HVMs because they hold PCI devices. The problem the patch worked around (GPU qubes with more than 3.5 GB of RAM, qubes-issues#4321) was fixed in Qubes itself and closed in January 2024. The current versions of the forum's gaming guide (19000) and of Neowutran's article no longer contain the patch.

## What the patch does (Qubes-Community guide, R4.1 section, from the repository history)

It unpacks `/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs` with `cpio` and inserts this before the line `# $dm_args and $kernel are separated with \n ...`:

```sh
vm_name=$(xenstore-read "/local/domain/$domid/name")
# Apply the patch only if the qube name start by "gpu_"
if [ $(echo "$vm_name" | grep -iEc '^gpu_' ) -eq 1 ]; then
 dm_args=$(echo "$dm_args" | sed -n '1h;2,$H;${g;s/\(-machine\nxenfv\)/\1,max-ram-below-4g=3.5G/g;p}')
fi
```

Then it repacks the archive and moves it over the packaged file, with no backup.

## What happens (lab, Qubes OS 4.3.2)

| Step | Result |
|---|---|
| Anchor line in the shipped `init` (xen-hvm-stubdom-linux 4.3.4) | present (line 186), so the patch applies as written |
| `rpm -V xen-hvm-stubdom-linux` after the patch | `SM5....T.  /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs` (exit 1) |
| Start an HVM named `gpu_e2e-u30` | `Start failed: internal error: libxenlight failed to create new domain` |
| Stubdomain console for that start | `+ vm_name=` then `Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000100` |
| Start an HVM with another name (`e2e-u30-hvm`) | the same failure |
| xenstore permissions on the name key (sys-net = domid 1, its stubdomain = domid 2) | `name = "sys-net" ... (n0,r1)`: only dom0 and the qube itself may read it |
| Restore the packaged file | `rpm -V` exit 0; the next HVM start got past the stubdomain again (QEMU started) |

The guide's goal on 4.3 is not reached by a per-qube route either. Passing the same option with core-admin's `qemu-extra-args` feature (`-machine max-ram-below-4g=3.5G`, present in 4.3.2's `xen.xml`) reached QEMU, but the 3,700 MB test HVM then printed nothing at all: 0 guest console lines from 16:47:47 until it was killed at 16:53:04, while its CPU time kept rising (86.7 s at 16:49:26, 194.1 s at 16:52:03, 222.8 s at 16:52:40; `poc/hang-evidence.txt`). On 4.3 the RAM layout is handled by Xen itself (qubes-vmm-xen 38be433, "Fix guest memory corruption caused by hvmloader"), and forcing QEMU's value fights that. No GPU was available, so the original large-BAR case was not tested.

## Am I affected?

In dom0:

```bash
rpm -V xen-hvm-stubdom-linux
```

Any output line for `/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs` means the file was changed. If HVMs (sys-net, sys-usb, Windows qubes) fail with "libxenlight failed to create new domain" and `/var/log/xen/console/guest-<qube>-dm.log` ends with `Kernel panic ... Attempted to kill init`, this patch is the likely cause.

## Workaround

Don't apply the patch on 4.2 or 4.3; it isn't needed there. To undo it, put the packaged file back. Use your own backup if you made one (`sudo cp -a <backup> /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs`). Without a backup, remove the inserted lines from the `init` in the guide's `stubroot` directory, repack with the same commands, and move the file back. Reinstalling the package with `qubes-dom0-update` needs a working network qube, which an HVM sys-net no longer is at that point.

## Verify

`rpm -V xen-hvm-stubdom-linux` prints nothing, and HVM qubes start.

## Scope and evidence

- Lab: private nested Qubes OS 4.3.2 on aws3 (xen-hvm-stubdom-linux 4.3.4, Xen 4.19.6, qubes-core-dom0 4.3.53), KSM on at L0, dom0 boot_id `d4945ae8-e0a9-4030-8d30-4fa6e14f970c`. Raw logs: `poc/t4.log` (first run; HVMs too large for free memory, but the patch steps and `rpm -V` are valid), `poc/t4b.log` (rerun with 3,700 MB HVMs), `poc/patched-gpu-dm-console.log` (stubdomain panic), `poc/feature-hvm-dm-console.log`, `poc/feature-hvm-guest-console.log` and `poc/hang-evidence.txt` (`qemu-extra-args` run); scripts `poc/t4-stubdom.sh`, `poc/t4b-stubdom-rerun.sh`, `poc/stubdom-r41-snippet.sh`. xenstore permissions, upstream history and link checks: `../lab/interactive-checks.txt`.
- Two HVMs were started with the patched file (one named `gpu_*`, one not), and both failed. sys-net and sys-usb were not restarted with it, because that would have cut the lab's network; they boot through the same stubdomain `init`.
- The R4.0 variant of the patch names files that no longer exist on 4.3 (`/usr/lib/xen/boot/stubdom-linux-rootfs`), so it fails at its first `cp`.
- History: `QubesOS/qubes-vmm-xen-stubdom-linux#44` ("qemu: fix TOLUD for PCI passthrough", 2022) fixed the RAM limit in the stubdomain for R4.1. It was replaced by the Xen-side change qubes-vmm-xen 38be433 (2023-12-27), and the stubdomain patch was removed in 4eba554 (2024-01-21). qubes-issues#4321 has been closed as completed since 2024-01-09.
