# Xen: two missing checks in the passthrough MSI bind can crash the host

When a device model binds a guest's passed-through interrupt as MSI:

- 04: Xen doesn't check that the pirq is an MSI interrupt. Binding a legacy (GSI) pirq as MSI crashed the source builds. On the shipped Qubes OS 4.3.2 hypervisor, Xen refused all three binds with `-EBUSY` instead of crashing.
- 05: Xen doesn't check that the device has MSI-X before it registers an MSI-X table. A plain MSI bind with a table address on a device without MSI-X crashed the shipped hypervisor, from a test program in the stub domain of the default `sys-net`, and the source builds.

The stock device model makes neither call: QEMU binds the legacy interrupt of a device first, and it passes a table address only for MSI-X. So the caller is a compromised stub domain or dom0. Under the Qubes OS threat model a host crash is a denial of service (`bug:low` for both). See the [audit notes](../../docs/audits/exp-u39-2026-12-14.md) for the classification under Xen's rules.

## Results

| Bug | Hypervisor | Result | Log |
|---|---|---|---|
| 04 | Shipped, from `sys-net` | `rc=-16`, host up | `shipped-hypervisor/logs/04-shipped-build-sys-net.log` |
| 04 | Shipped, from `sys-usb`, two tries | `rc=-16`, host up | `shipped-hypervisor/logs/04-shipped-build-sys-usb.log` |
| 04 | Rebuild with seven test changes | `rc=-22`, host up | `shipped-hypervisor/logs/04-test-build-all-seven.log` |
| 04 | The same rebuild without changes | `rc=-16`, host up | `shipped-hypervisor/logs/04-reverted-build.log` |
| 04 | Source build, stock debug | host crash, assertion `MSI_IRQ(desc - irq_desc)` failed | `source-builds/traces/01-c5-before-stock-debug.log` |
| 04 | Source build, stock release | host crash, `FATAL PAGE FAULT` | `source-builds/traces/03-c5-before-stock-release.log` |
| 04 | Source builds, prototype debug and release | `pt_irq_create_bind failed (-22)`, host up | `source-builds/traces/02-c5-after-patched-debug.log`, `04-c5-after-patched-release.log` |
| 05 | Shipped `xen-hypervisor-4.19.6-7.fc41` | host crash, `FATAL PAGE FAULT` in `msixtbl_pt_register`, address 0 | `shipped-hypervisor/logs/05-shipped-build.log` |
| 05 | Rebuild with seven test changes | `rc=-22`, host up | `shipped-hypervisor/logs/05-test-build-all-seven.log` |
| 05 | The same rebuild without changes | host crash, `FATAL PAGE FAULT` in `msixtbl_pt_register` | `shipped-hypervisor/logs/05-reverted-build.log` |
| 05 | Source builds, stock debug and release | host crash, `FATAL PAGE FAULT` | `source-builds/traces/05-c6a-before-stock-debug.log`, `07-c6a-before-stock-release.log` |
| 05 | Source builds, prototype debug and release | `pt_irq_create_bind failed (-22)`, host up | `source-builds/traces/06-c6a-after-patched-debug.log`, `08-c6a-after-patched-release.log` |

In two of the three shipped tries of 04, the test program first unbound the legacy interrupt from the guest (`unbindpci ... rc=0`), and the MSI bind still returned `-EBUSY`. The logs don't show why. Dom0 may still hold the device's legacy interrupt, but that wasn't checked.

## Setup

Runs on the shipped hypervisor, 15 December 2026:

- Qubes OS 4.3.2 nested under KVM with emulated Intel VT-d and interrupt remapping. KSM was on in the outer host (`ksm_run=1` in each log), which can change timing but not these results.
- Xen options: the Qubes OS defaults plus `console=vga,com1 com1=115200,8n1 noreboot`.
- The caller is a test program in the stub domain of `sys-net` or `sys-usb`, standing in for a compromised device model.
- One device is an emulated MSI-only AHCI controller assigned to `sys-net`, at `00:12.0` in dom0. The other is the emulated xHCI of `sys-usb`, at `00:11.0`.

| Hypervisor | sha256 of `/boot/xen-4.19.6.gz`, as each log prints it |
|---|---|
| Shipped `xen-hypervisor-4.19.6-7.fc41`, a release build | `03dbf51f24df...` |
| Release rebuild of the same source with seven test changes, one each for bugs 01 to 05, 08 and 09 of this audit | `5cc46915c939...` |
| The same rebuild without changes | `b026ff7dab26...` |

Runs on source builds, 14 December 2026:

- Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit.
- Nested under QEMU Q35 with KVM and emulated Intel VT-d. KSM was on in the outer host, which can change timing but not these results.
- A small dom0 with the `xl` toolstack and an HVM test guest. A Xen Test Framework PV domain played the device model. The lab gave it device-model rights over the test guest with `xc_domain_set_target`. It also gave it the right to the legacy interrupt of the device, as `irq_permission(d2, gsi 20) rc=0` in each log shows.

| Source build | Start of the `xen.gz` sha256 |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Prototype debug | `dc4311b87880fd2a` and `363ab09110edc3ad` |
| Prototype release | `fd92b84c80a70322` and `9a193be6fd3c96b9` |

## Reproduce

The 05 bind crashes an affected host, so run it only on a test system.

| File | What it does |
|---|---|
| `shipped-hypervisor/scripts/dm-install.sh` | adds the test program and a command loop to the Qubes stub domain images, keeps backups, attaches the AHCI controller to `sys-net` and restarts `sys-net` and `sys-usb` |
| `shipped-hypervisor/scripts/restore-stubdom.sh` | puts the original stub domain images back |
| `shipped-hypervisor/poc/dmprobe.c` | the test program that runs in the stub domain |
| `shipped-hypervisor/scripts/dm-run.sh <tag> 04` or `05` | issues one bind from the stub domain of `sys-net` |
| `shipped-hypervisor/scripts/dmcmd.sh` | runs one command of the test program in a stub domain, from dom0 |
| `source-builds/poc/dmprobe-main.c` | the Xen Test Framework domain of the source-build runs |

## Must keep working

Linux in an HVM test guest still gets 3 MSI-X vectors on its passed-through e1000e and answers 3 of 3 pings on the prototype release build (`source-builds/traces/09-regression-patched-release.log`).

## Not tested

- Real hardware. All runs used emulated VT-d.
- 04 on the shipped hypervisor with a device whose legacy interrupt dom0 doesn't hold.
- A side issue in the same code: an unbind of a pirq that was bound without a table address still drops the reference count of the table entry, by source reading. The first pass checked it in a combined run, part 1 of traces `03` and `04` in the [MSI-X mask-all proof](../xenproject__xen__msix-host-maskall-leak/README.md). The mask state didn't change on either build, so the check was inconclusive.

## Notes on the logs

Only internal names changed. Lab paths and names became `<lab>` and `lab`. The build path in the assertion line became `...lab/src/`. The identifiers and keys of the test program use `probe`.

Models used: finding, the runs on source builds and their test domain by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of those logs by Claude Opus 5.5 and Claude Fable 5.2, runs on the shipped hypervisor, the stub domain test program and its scripts by Claude Opus 5.5, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
