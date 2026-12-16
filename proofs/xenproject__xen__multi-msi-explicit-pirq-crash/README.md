# Xen: a multi-vector MSI request with an explicit pirq and zero vectors crashes the host

A device model that asks for a multi-vector MSI with an explicit pirq number skips the vector count check of Xen. With a count of 0, Xen takes a general protection fault and the whole host goes down. This happened on the shipped Qubes OS 4.3.2 hypervisor, from a test program in the stub domain of the default `sys-net`, and on source builds. Builds with a count check refused the request with `-EDOM` (`rc=-33`) and stayed up.

Only a device model can ask for a multi-vector MSI, and the stock device model never does: neither QEMU nor libxc uses that request type. So the requester is a compromised stub domain or dom0. Under the Qubes OS threat model a host crash is a denial of service (`bug:low`). See the [audit notes](../../docs/audits/exp-u39-2026-12-14.md) for the classification under Xen's rules.

## Results

| Hypervisor | Result | Log |
|---|---|---|
| Shipped `xen-hypervisor-4.19.6-7.fc41` | host crash, `GENERAL PROTECTION FAULT` in `pci_enable_msi` | `shipped-hypervisor/logs/shipped-build.log` |
| Rebuild with seven test changes | `rc=-33`, host up | `shipped-hypervisor/logs/test-build-all-seven.log` |
| The same rebuild without changes | host crash, `GENERAL PROTECTION FAULT` in `pci_enable_msi` | `shipped-hypervisor/logs/reverted-build.log` |
| Source build, stock debug | host crash, `GENERAL PROTECTION FAULT` | `source-builds/traces/01-before-stock-debug.log` |
| Source build, prototype debug | host up | `source-builds/traces/02-after-patched-debug.log` |
| Source build, stock release | host crash, `GENERAL PROTECTION FAULT` | `source-builds/traces/03-before-stock-release.log` |
| Source build, prototype release | `rc=-33`, host up | `source-builds/traces/04-after-patched-release.log` |

The prototype debug log gives no test domain return code.

## Setup

Runs on the shipped hypervisor, 15 December 2026:

- Qubes OS 4.3.2 nested under KVM with emulated Intel VT-d and interrupt remapping. KSM was on in the outer host (`ksm_run=1` in each log), which can change timing but not these results.
- Xen options: the Qubes OS defaults plus `console=vga,com1 com1=115200,8n1 noreboot`.
- The requester is a test program in the stub domain of `sys-net`, standing in for a compromised device model.
- The device is an emulated MSI-only AHCI controller assigned to `sys-net`, at `00:12.0` in dom0.

| Hypervisor | sha256 of `/boot/xen-4.19.6.gz`, as each log prints it |
|---|---|
| Shipped `xen-hypervisor-4.19.6-7.fc41`, a release build | `03dbf51f24df...` |
| Release rebuild of the same source with seven test changes, one each for bugs 01 to 05, 08 and 09 of this audit | `5cc46915c939...` |
| The same rebuild without changes | `b026ff7dab26...` |

Runs on source builds, 14 December 2026:

- Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit.
- Nested under QEMU Q35 with KVM and emulated Intel VT-d. KSM was on in the outer host, which can change timing but not these results.
- A small dom0 with the `xl` toolstack and an HVM test guest. A Xen Test Framework PV domain played the device model. The lab gave it device-model rights over the test guest with `xc_domain_set_target`, as `set_target(d2 -> d1) rc=0` in each log shows.

| Source build | Start of the `xen.gz` sha256 |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Prototype debug | `363ab09110edc3ad` |
| Prototype release | `9a193be6fd3c96b9` |

## Reproduce

The request crashes an affected host, so run it only on a test system.

| File | What it does |
|---|---|
| `shipped-hypervisor/scripts/dm-install.sh` | adds the test program and a command loop to the Qubes stub domain images, keeps backups, attaches the AHCI controller to `sys-net` and restarts `sys-net` and `sys-usb` |
| `shipped-hypervisor/scripts/restore-stubdom.sh` | puts the original stub domain images back |
| `shipped-hypervisor/poc/dmprobe.c` | the test program that runs in the stub domain |
| `shipped-hypervisor/scripts/dm-run.sh <tag> 03` | issues the request from the stub domain of `sys-net` |
| `shipped-hypervisor/scripts/dmcmd.sh` | runs one command of the test program in a stub domain, from dom0 |
| `source-builds/poc/dmprobe-main.c` | the Xen Test Framework domain of the source-build runs |

## Must keep working

Linux in an HVM test guest still gets 3 MSI-X vectors on its passed-through e1000e and answers 3 of 3 pings on the prototype release build (`source-builds/traces/05-regression-patched-release.log`).

## Not tested

- Real hardware. All runs used emulated VT-d.
- A multi-vector MSI request with an explicit pirq and a count above 0.

## Notes on the logs

Only internal names changed. Lab paths and names became `<lab>` and `lab`. The identifiers and keys of the test program use `probe`.

Models used: finding, the runs on source builds and their test domain by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of those logs by Claude Opus 5.5 and Claude Fable 5.2, runs on the shipped hypervisor, the stub domain test program and its scripts by Claude Opus 5.5, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
