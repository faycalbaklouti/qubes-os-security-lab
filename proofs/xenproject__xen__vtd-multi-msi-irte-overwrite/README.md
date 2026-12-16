# Xen: on Intel VT-d, a two-vector MSI request overwrites another device's interrupt remapping entry

When a device model asks Xen for an MSI with two or more vectors on Intel VT-d, Xen can write the extra vectors into remapping entries that belong to other devices. In these runs, the live entry of a dom0 device took the source ID of the requesting device. This happened on the shipped Qubes OS 4.3.2 hypervisor and on source builds. Builds where the allocator returns the start of the free block kept the dom0 entry intact.

By the VT-d rules, the hardware will then reject the interrupts of the overwritten device, because their source ID no longer matches the entry. The requesting device can only raise its own vector through that entry. So the effect is lost interrupts for another device, not access to its data. The runs didn't check interrupt delivery.

Only a device model can ask for a multi-vector MSI, and the stock device model never does: neither QEMU nor libxc uses that request type. So the requester is a compromised stub domain or dom0, and under the Qubes OS threat model this is a denial of service (`bug:low`). See the [audit notes](../../docs/audits/exp-u39-2026-12-14.md) for the classification under Xen's rules.

## Results

The source ID (SID) identifies the permitted device. The dom0 and xHCI SIDs were `00fa` and `0088` on the shipped hypervisor, `0030` and `0028` on source builds.

| Hypervisor | dom0 entry before | dom0 entry after the request | Log |
|---|---|---|---|
| Shipped `xen-hypervisor-4.19.6-7.fc41` | `0x002f`: SID `00fa`, vector `62` | SID `0088`, vector `5b` | `shipped-hypervisor/logs/shipped-build.log` |
| Rebuild with seven test changes | `0x0032`: SID `00fa`, vector `ed` | unchanged | `shipped-hypervisor/logs/test-build-all-seven.log` |
| The same rebuild without changes | `0x0032`: SID `00fa`, vector `6c` | SID `0088`, vector `ed` | `shipped-hypervisor/logs/reverted-build.log` |
| Source build, stock debug | `0027`: SID `0030`, vector `53` | SID `0028`, vector `8b` | `source-builds/traces/01-before-stock-debug.log` |
| Source build, prototype debug | `0027`: SID `0030`, vector `5b` | unchanged | `source-builds/traces/02-after-patched-debug.log` |
| Source build, stock release | `0027`: SID `0030`, vector `5b` | SID `0028`, vector `83` | `source-builds/traces/03-before-stock-release.log` |
| Source build, prototype release | `0027`: SID `0030`, vector `5b` | unchanged | `source-builds/traces/04-after-patched-release.log` |

Each run first leaves a free block of two entries right before the dom0 entry. Then the requester asks for a two-vector MSI. Stock Xen returns the last index of the free block, and the second vector lands on the dom0 entry. With the change, the two vectors take the free block.

## Setup

Runs on the shipped hypervisor, 15 December 2026:

- Qubes OS 4.3.2 nested under KVM with emulated Intel VT-d and interrupt remapping. KSM was on in the outer host (`ksm_run=1` in each log), which can change timing but not these results.
- Xen options: the Qubes OS defaults plus `console=vga,com1 com1=115200,8n1 noreboot`.
- The requester is a test program in the stub domain of the default `sys-usb`, standing in for a compromised device model. The device is the emulated NEC xHCI of the outer host, with MSI for 16 vectors and with MSI-X.
- The dom0 device is the AHCI controller at `00:1f.2`.

| Hypervisor | sha256 of `/boot/xen-4.19.6.gz`, as each log prints it |
|---|---|
| Shipped `xen-hypervisor-4.19.6-7.fc41`, a release build | `03dbf51f24df...` |
| Release rebuild of the same source with seven test changes, one each for bugs 01 to 05, 08 and 09 of this audit | `5cc46915c939...` |
| The same rebuild without changes | `b026ff7dab26...` |

Runs on source builds, 14 December 2026:

- Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit.
- Nested under QEMU Q35 with KVM and emulated Intel VT-d. KSM was on in the outer host, which can change timing but not these results.
- A small dom0 with the `xl` toolstack and an HVM test guest. A Xen Test Framework PV domain played the device model. The lab gave it device-model rights over the test guest with `xc_domain_set_target`, as `set_target(d2 -> d1) rc=0` in each log shows.
- The requesting device is the emulated NEC xHCI (`00:05.0`) of the test guest. The dom0 device at `00:06.0` supports only MSI.

| Source build | Start of the `xen.gz` sha256 |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Prototype debug | `363ab09110edc3ad` |
| Prototype release | `9a193be6fd3c96b9` |

## Reproduce

| File | What it does |
|---|---|
| `shipped-hypervisor/scripts/dm-install.sh` | adds the test program and a command loop to the Qubes stub domain images, and keeps backups |
| `shipped-hypervisor/scripts/restore-stubdom.sh` | puts the original stub domain images back |
| `shipped-hypervisor/poc/dmprobe.c` | the test program that runs in the stub domain |
| `shipped-hypervisor/scripts/run01.sh <tag>` | runs `dm01.py` in dom0 and keeps its output with the run header |
| `shipped-hypervisor/scripts/dm01.py` | sends the requests through `dmcmd.sh` and prints the remapping entries before and after |
| `shipped-hypervisor/scripts/dmcmd.sh` | runs one command of the test program in a stub domain, from dom0 |
| `source-builds/poc/dmprobe-main.c` | the Xen Test Framework domain of the source-build runs |

## Must keep working

- With the change, the two-vector request still succeeds (`rc=0`) and gets two entries, on the rebuild with the test changes and on the prototype builds.
- Linux in an HVM test guest still gets 3 MSI-X vectors on its passed-through e1000e and answers 3 of 3 pings on the prototype release build (`source-builds/traces/05-regression-patched-release.log`).

## Not tested

- Real hardware. All runs used emulated VT-d.
- Interrupt delivery for the overwritten device after the run.
- AMD IOMMUs. Their allocator returns an aligned free block, by source reading.

## Notes on the logs

Only internal names changed. Lab paths and names became `<lab>` and `lab`. The identifiers and keys of the test program use `probe`.

Models used: finding, the runs on source builds and their test domain by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of those logs by Claude Opus 5.5 and Claude Fable 5.2, runs on the shipped hypervisor, the stub domain test program and its scripts by Claude Opus 5.5, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
