# Xen 4.19.6-7 and 4.22.0-1.18: XTF on installed Qubes systems, and the PV64 tests with and without FRED

All 147 Xen test instances gave identical results on the R4.3 hypervisor and the R4.4 development hypervisor. In the emulator, all 39 PV64 tests built here gave identical results with FRED on and off. Only the audit's own FRED tests behave differently, as [advisory 79](../../advisories/02-outside-threat-model-worth-fixing/79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md) describes.

This folder belongs to the [audit of 15 December 2026](../../docs/audits/exp-u56-2026-12-15.md).

## Setup

| Run | Xen | Where it ran |
|---|---|---|
| XTF, R4.3 | `xen-hypervisor-4.19.6-7.fc41`, dom0 kernel `6.18.66-2.qubes.fc41` | a Qubes OS 4.3.2 test system in a KVM virtual machine, 10 vCPUs |
| XTF, R4.4 | `xen-hypervisor-4.22.0-1.18.fc41`, dom0 kernel `6.18.66-2.qubes.33.fc41` | a copy of an installed R4.4 development system in a KVM virtual machine, 4 vCPUs |
| PV64 tests with and without FRED | Xen 4.22.0 built from `RELEASE-4.22.0` with the R4.4 package configuration | Bochs at commit 1a795b1c94c3 with its `wildcat_lake` CPU model, which emulates FRED, and 1 CPU |

KSM was on at each host, which matters only for timing and memory results, not for these functional tests. All XTF binaries came from one XTF clone at commit 453490df6f65 of 29 August 2025, the base that the build record of the FRED tests names ([excerpt](fred-pv64-sweep/build-record-excerpt.txt)). The PV64 runs used the stock image from the [FRED proof folder](../xen__x86-fred-eretu-event-leak/README.md). Each run's metadata records its hash.

## XTF on the two installed systems

[`qubes-labs/xtf-run.py`](qubes-labs/xtf-run.py) creates one domain per test with `xl`, waits for its result line and destroys it. It ran the categories functional, utility, special and xsa, and left out the tests still in development. In this folder the test domains are named `xtf-test-<environment>-<test>`, which replaces a lab-specific prefix.

dom0 in Qubes has no QEMU for domains that `xl` creates, so the HVM tests were booted as PVH guests. A first run on the R4.3 system booted them as HVM, and 52 of its 63 tests couldn't be created. Its results are in [`results-4.19.6-7-run1-hvm-as-hvm.json`](qubes-labs/results-4.19.6-7-run1-hvm-as-hvm.json).

| Result | R4.3, 4.19.6-7 | R4.4, 4.22.0-1.18 |
|---|---:|---:|
| SUCCESS | 88 | 88 |
| SKIP | 27 | 27 |
| CREATE-FAILED | 27 | 27 |
| NO-RESULT | 3 | 3 |
| FAILURE | 1 | 1 |
| ERROR | 1 | 1 |

Per-instance results match on both systems ([`results-4.19.6-7.json`](qubes-labs/results-4.19.6-7.json), [`results-4.22.0-1.18.json`](qubes-labs/results-4.22.0-1.18.json)). Non-SUCCESS results had the same causes on both systems, mostly the Qubes build configuration:

| Tests | Result | What the output shows |
|---|---|---|
| 22 tests of the `pv32pae` environment | CREATE-FAILED | `cannot (re-)build domain: -3`. The Qubes build has no 32-bit PV support (`CONFIG_PV32` is off). |
| 5 tests with the `shadow` variation | CREATE-FAILED | `domain creation fail: Operation not supported`. Shadow paging is off (`CONFIG_SHADOW_PAGING`). |
| `hvm32-fep` | FAILURE | The forced-emulation prefix is unavailable (`CONFIG_HVM_FEP` is off). |
| `pv64-xsa-255` | ERROR | `Error initialising grant table: -19` |
| `hvm32-xsa-472-1`, `-2` and `-3` | NO-RESULT | An unhandled `#GP` inside the test, booted as PVH. The tests are about the Viridian reference TSC page, which a PVH guest doesn't have, so this is probably the reason. |
| 23 tests | SKIP | They mention the forced-emulation prefix. |
| 4 tests | SKIP | No PV superpages (`xsa-167`), no linear page tables (`xsa-182`), no working HPET (`xsa-261`), no DBEXT (`xsa-444`). |

### The FRED test of advisory 79 on the installed systems

The audit's test `pv-ldt-return` passed on both systems ([R4.3](qubes-labs/probe-pv-ldt-return-4.19.6-7.json), [R4.4](qubes-labs/probe-pv-ldt-return-4.22.0-1.18.json)). Xen 4.19.6 has no FRED code. On the R4.4 system, Xen printed `Using IDT event delivery`, because the host CPU has no FRED ([console excerpt](qubes-labs/probe-pv-ldt-return-4.22.0-1.18-console-excerpt.txt)). So the test fails only when Xen uses FRED.

### EPT paging-write on the R4.4 system

[A filtered boot log](qubes-labs/vmx-features-4.22.0-1.18.txt) holds the lines of `xl dmesg` on the R4.4 system about VMX features, EPT and HAP. EPT is the only advanced VMX feature that Xen lists, with no `EPT Paging-Write`. So the EPT gap in the [source review](../xenproject__xen__4.22-guest-reachable-source-review/README.md#not-reachable-in-qubes-ept-paging-write-with-the-r_pw-access-setting) couldn't be exercised on this system.

## The PV64 tests with FRED on and off

[The sweep script](fred-pv64-sweep/scripts/bochs-sweep.sh) booted each of the 39 PV64 tests as dom0, once with `fred=1` and once with `fred=0`, through [the run script](fred-pv64-sweep/scripts/bochs-run.sh). Every run confirmed FRED with `fred=1` or IDT with `fred=0`. All results matched across the two modes ([`sweep-results.txt`](fred-pv64-sweep/sweep-results.txt)):

| Result in both modes | Tests |
|---|---:|
| SUCCESS | 29 |
| SKIP | 6 |
| ERROR | 3 |
| crash of the test | 1 |

Failures in both modes:

- `pv-iopl` printed `Unknown test to run`. It needs a variation on its command line.
- `xsa-296` printed `Error: Insufficient vcpus`. It needs two vCPUs.
- `xsa-316` printed `Error: Unexpected result: 0/0`.
- `debug-regs` stopped with an unhandled `#GP` inside the test.

In both modes, `pv-iopl` passed with either variation and `xsa-296` passed with two vCPUs. The [runs](fred-pv64-sweep/runs/) whose names start with `stock-test` and the [batch log](fred-pv64-sweep/batch-r44.log) show these reruns. Neither `xsa-316` nor `debug-regs` was investigated further because both failed identically in both modes.

## Reproduce

On a Qubes test system, copy an XTF build and `xtf-run.py` to dom0. This command creates and destroys test domains:

```sh
python3 xtf-run.py <xtf install dir> functional,utility,special,xsa <output dir> pvh
```

The sweep: build Bochs and a Xen 4.22.0 image as steps 1 and 2 of the [FRED proof folder](../xen__x86-fred-eretu-event-leak/README.md#reproduce) describe, and the PV64 tests from XTF 453490df6f65. Then run `sh scripts/bochs-sweep.sh`. Both scripts run in `/work/bochs`, which replaces the lab path here and in the Bochs configurations in `runs/`.

## What was not covered

- Real hardware, and FRED hardware in particular. No CPU in the labs has FRED.
- The HVM tests as HVM guests, and the XTF tests still in development.
- A closer look at `xsa-316`, `debug-regs` and the NO-RESULT tests.

## Files

| Path | What it is |
|---|---|
| [`qubes-labs/`](qubes-labs/) | the XTF runner, result files and console logs of both systems, the probe results and the VMX feature lines |
| [`fred-pv64-sweep/`](fred-pv64-sweep/) | the sweep scripts, test list and results, the batch log with the reruns, and one folder per run with its serial log, Bochs configuration, Bochs output and metadata |

Boot IDs are replaced by `<removed>` and the host name in the metadata by `emulation-host`. Nothing else was changed.

Models used: XTF runs, the PV64 runs and their reruns by Claude Opus 5.5, check of the XTF comparison by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
