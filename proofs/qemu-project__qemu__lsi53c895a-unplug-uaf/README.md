# QEMU lsi53c895a: unplugging the controller from its own SCRIPTS leaves a use-after-free

A qube's kernel can make the SCRIPTS program of its emulated LSI SCSI controller write to a PCI unplug register. QEMU then unplugs and frees the controller while the SCRIPTS still run, and goes on using the freed memory. AddressSanitizer reports a heap use-after-free on upstream QEMU master and in the R4.4 stubdomain QEMU (11.1.3). The R4.3.2 stubdomain QEMU (9.0.2) shows it as shipped in two of three reproducers, and tracker patch [`11326c`](../../patches/verified/xen-qemu/11326c-qemu-902-lsi53c895a-unplug-msgout.patch) removes it there.

Unmodified master, ACPI eject reproducer, from [`first-runs/master-unmodified.txt`](first-runs/master-unmodified.txt) with frames cut:

```text
==3776835==ERROR: AddressSanitizer: heap-use-after-free on address 0x50400002207c at pc 0x5dc95bc2e401 bp 0x7ffc015ee400 sp 0x7ffc015ee3f8
READ of size 4 at 0x50400002207c thread T0
    #0 0x5dc95bc2e400 in timer_mod util/qemu-timer.c:500:40
    #1 0x5dc95aa15511 in lsi_execute_script hw/scsi/lsi53c895a.c:1125:9
0x50400002207c is located 44 bytes inside of 48-byte region [0x504000022050,0x504000022080)
freed by thread T0 here:
    #1 0x5dc95a9187c1 in pci_qdev_unrealize hw/pci/pci.c:1518:9
    #8 0x5dc95a25753b in acpi_pcihp_eject_slot hw/acpi/pcihp.c:215:21
```

This is tracked as a bug, not a security issue. Only code with full control of the qube can program the controller this way, and the runs show only QEMU itself failing. The runs had no Xen, but under the Qubes design this QEMU runs in the qube's own stubdomain. Code execution inside that stubdomain can't be ruled out for a use-after-free, but the stubdomain serves only the qube that attacks it. In the [live check](#live-check), the Qubes-provided kernel of a default HVM asked QEMU to unplug its emulated disks at the start of boot. According to the QEMU source, that unplug also removes the controller. The QEMU maintainers also keep this device out of their security process. On QEMU issue [#3677](https://gitlab.com/qemu-project/qemu/-/work_items/3677), one of them wrote: "The LSI device is classified under the non-virtualization use case so excluded from handling as a security issue".

[Advisory 30](../../advisories/02-outside-threat-model-worth-fixing/30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md) covers this bug as QSTUB-02. The advisory rates the bug MEDIUM on Qubes OS 4.3.2, and HIGH upstream and on HVMs that boot their own kernel, have a read-only or SCSI disk and don't unplug the emulated disks. It counts memory corruption in a stubdomain as the first step of an attack on Xen or dom0, but it shows no second step, and neither do these runs. So the bug is tracked here as `bug:low`, even on such an HVM. The earlier test of advisory 30 built the controller code of 9.0.2 into a unit test with stand-ins for the rest of QEMU, and ran it before and after `11326c` ([log](../../verification/verified-patches/xen-qemu/asan-11326c-lsi53c895a.log)). The runs here use complete QEMU builds of all three trees. The [audit notes](../../docs/audits/exp-u47-2026-12-14.md) list the other results of the audit.

"As shipped" on this page means the shipped source rebuilt with sanitizers, not the package binary. The [build tags][tags] of the fuzzing proof list the test-only changes that some builds also carry.

## Results

Ten builds with AddressSanitizer and UndefinedBehaviorSanitizer, each reproducer run once ([`matrix/matrix-70runs.txt`](matrix/matrix-70runs.txt), one log per run in `matrix/`). "UAF" is an AddressSanitizer heap use-after-free. "clean" means QEMU ran the whole trace with no report.

| QEMU build | eject | eject + clock | single-step |
|---|---|---|---|
| master, unmodified | UAF | UAF | UAF |
| master + prototype fix | clean | clean | clean |
| master, fix reverted | UAF | UAF | UAF |
| 11.1.3 + Qubes `main` | UAF | UAF | UAF |
| 11.1.3 + prototype fix | clean | clean | clean |
| 11.1.3, fix reverted | UAF | UAF | UAF |
| 9.0.2 + Qubes `release4.3`, as shipped | clean | UAF | UAF |
| 9.0.2 + `0019` | clean | UAF | UAF |
| 9.0.2 + `0019` + `11326c` | clean | clean | clean |
| 9.0.2 + `0019`, `11326c` reverted | clean | UAF | UAF |

Each fix build carries both fixes of the matrix: the LSI fix and the IDE prototype. Each reverted build drops both and is byte-identical to the same tree built without them ([`matrix/SHA256SUMS.txt`](matrix/SHA256SUMS.txt)). Apart from the shipped build, the 9.0.2 builds carry tracker patch `0019`. Neither `0019` nor the IDE prototype touches the LSI controller code: `0019` changes the IDE emulation and the block layer.

The three reproducers program the same SCRIPTS memory move to the PIIX4 ACPI hotplug eject register. They differ only in what follows:

| Reproducer | What follows the eject | What AddressSanitizer reports |
|---|---|---|
| eject (`qstub02-acpi.qtest`) | nothing | master and 11.1.3: a 4-byte read of the freed 48-byte SCRIPTS timer in `timer_mod()` |
| eject + clock (`qstub02-acpi-clock.qtest`) | the QEMU clock is stepped, so timers fire and freed objects are released | as above; on 9.0.2 a 4-byte write into the freed 12,160-byte controller state in `scripts_timer_cb()` |
| single-step (`qstub02-acpi-ssm.qtest`) | the controller runs in single-step mode | all three trees: a 1-byte read of the freed 256-byte PCI configuration space in `pci_get_byte()`, with no clock step |

The first tests repeated the reproducers three times on master. Without the fix, the eject and eject + clock reproducers showed the use-after-free in all 3 runs each. With the prototype fix, both were clean in all 3 runs. With the fix reverted, the eject reproducer showed it again in all 3 runs. The logs are in `raw-runs/`, and the first clean run of each fixed series is in `first-runs/`. On 9.0.2 as shipped, the eject reproducer was clean and eject + clock showed the use-after-free. With the QEMU fixes of this tracker, which include `11326c`, both were clean (`first-runs/r43-*.txt`).

Replays in the QEMU fuzz binary match the eject column: a use-after-free on the master and 11.1.3 fuzz builds. They show nothing on the two 9.0.2 fuzz builds or with the prototype fix ([`first-runs/fuzz-binary-routes.txt`](first-runs/fuzz-binary-routes.txt)). The fuzz binary also took a second route to the bug, in which the SCRIPTS send the disk-unplug request to the unplug port of the Xen platform device instead of the ACPI register. That route needs a test-only switch that lets the Xen platform device start without Xen, so the plain reproducers use the ACPI register.

With the prototype fix, three QEMU tests still pass on master: the 3 cases of the LSI fuzz regression test, the 6 CD-ROM boot cases and the 10 disk geometry cases. The disk geometry test skipped its override cases, which need `qemu-img`. One CD-ROM case boots through the LSI controller. The logs are in [`first-runs/qemu-tests/`](first-runs/qemu-tests/).

## Upstream

QEMU issue [#3777](https://gitlab.com/qemu-project/qemu/-/work_items/3777), "hw/scsi/lsi53c895a: heap-use-after-free via SCRIPTS-triggered ACPI PCI hot-unplug", reported this kind of use-after-free on 6 May 2026. A maintainer closed it on 15 July 2026 as a duplicate of [#3677](https://gitlab.com/qemu-project/qemu/-/work_items/3677). That issue is a use-after-free through the MMIO BAR of the controller, and it was closed the same morning. Master v11.2.0-rc4 still shows the use-after-free in the matrix above, so the fix for #3677 doesn't cover the unplug case. Earlier work in this tracker missed #3777. Nothing from this folder was sent upstream.

## Fix state

On 9.0.2, tracker patch [`11326c`](../../patches/verified/xen-qemu/11326c-qemu-902-lsi53c895a-unplug-msgout.patch) removes the use-after-free from the two reproducers that show it there. The eject reproducer is clean on 9.0.2 with and without it.

For master and 11.1.3, a prototype fix stops SCRIPTS and clears the SCRIPTS timer when the controller is unrealized, and stops a running SCRIPTS loop once the device is gone. The prototype removed all three variants, and its revert brought them back. The prototype isn't published here, because it hasn't been reviewed as a patch.

## Live check

The live check ran on a Qubes OS 4.3.2 test system installed in a KVM virtual machine. It started one throwaway HVM, called `test-hvm` in the logs, three times. The first start, with the default kernel, saved the early boot log and checked for QEMU processes in dom0. The two other starts read the device-model command line of the qube from XenStore, once with the default kernel and once with the kernel set to empty.

- With the Qubes-provided kernel, which is the default, the command line has the LSI controller with a read-only SCSI disk for `/dev/xvdd`. The kernel of the qube logs at time 0.000000 that it unplugs the emulated disks, before any program in the qube runs.
- With the kernel set to empty and no read-only disk, the command line has no LSI controller, only the three IDE disks.

In QEMU, that disk unplug also removes the LSI controller. The live check didn't observe this. It follows from the QEMU source and from the second route of the fuzz binary, which triggers this bug through the same unplug request. The process check found no QEMU process in dom0. So a qube can reach this bug only if its device model has the controller and its kernel doesn't unplug it. An HVM that boots its own kernel with a read-only disk attached is probably such a case, but it wasn't started live.

| Live lab item | Value |
|---|---|
| Qubes OS | 4.3.2, installed in a KVM virtual machine |
| Packages | `xen-hypervisor-4.19.6-7.fc41`, `xen-hvm-stubdom-linux-4.3.4-1.fc41`, `qubes-core-dom0-4.3.55-1.fc41`, dom0 kernel `6.18.66-2.qubes.fc41` |
| KSM | off in dom0, on at the KVM host; nothing here depends on it |

## Setup

| Item | Value |
|---|---|
| QEMU sources | master `20c0565dea3cafee2ac9f1e9e28b4ee2b1df7746`; 11.1.3 and 9.0.2 release tarballs, SHA-512 checked against `qubes-vmm-xen-stubdom-linux` |
| Qubes patch queues | `qubes-vmm-xen-stubdom-linux` `main` at `33cfacfd50a1`, `release4.3` at `45b6b8687b08` |
| Tracker patches | as of tracker commit `3dd87dd152b3` |
| Builds | Ubuntu clang 18.1.3, sanitizers with `--enable-asan --enable-ubsan` on master and 11.1.3 and with `--enable-sanitizers` on 9.0.2; run under qtest, no Xen |
| Hosts | two Ubuntu build hosts with KSM on; no result here depends on timing or memory accounting |

## How to reproduce

Build `qemu-system-i386` from QEMU master with `--target-list=i386-softmmu --enable-asan --enable-ubsan`. Then run this, with `<build>` as the build directory:

```sh
sh reproducer/run.sh <build>/qemu-system-i386 reproducer/qstub02-acpi.qtest
```

The script starts QEMU with one LSI controller and a read-only SCSI disk. Its driver sends the trace one command at a time and waits for each answer. A non-zero exit status means QEMU reported an error. The other two traces in `reproducer/` run the same way. On 9.0.2 as shipped, use one of those two, because the eject trace is clean there. The script passes no other options to QEMU, so use the binary in its build directory, where QEMU finds its firmware.

## What was not tested

- The reproducers inside a live HVM. That needs an HVM that keeps the controller after boot.
- Windows and other guests, and QEMU releases other than the three trees above.

## Files

| Path | What |
|---|---|
| `reproducer/` | the three qtest traces, the lockstep driver and `run.sh` |
| `matrix/` | the ten-build matrix (it also has the IDE rows), one log per run, SHA-256 of each build, the QEMU LSI fuzz regression test on master |
| `first-runs/` | the first run per build and reproducer, the fuzz-binary routes, and the QEMU tests with the prototype fix; the 11.1.3 runs here used the `main2` and `main2q` builds, which carry the two DMA-helper patches ([build tags][tags]) |
| `raw-runs/` | every run of the first tests, including the three-run series and the gdb sessions on the fuzz binary |
| `live/` | `live-lab-default-hvm-boot.log` has the early boot of the first start and the check for QEMU processes in dom0; `live-lab-dm-argv.log` has the device-model command lines of the other two starts |

[tags]: ../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-14/README.md#builds

In the logs, neutral names such as `test-hvm` replace lab host names, internal work paths, internal audit labels, the name and UUID of the qube and machine IDs. Nothing else was changed. The binary fuzz inputs and the prototype fix are not included.

Models used: finding from an earlier audit pass (advisory 30), reproducer by Claude Opus 5.5 and Gemini 4 Neon, prototype fix by Gemini 4 Carbon, second pass by Gemini 4 Carbon and Gemini 4 Neon, live check by Gemini 4 Carbon, review of this text by Gemini 4 Neon, Gemini 4 Carbon, GPT 6.3 Astra and, as a fallback, Claude Opus 5.5, text by Claude Opus 5.5, fact checks by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
