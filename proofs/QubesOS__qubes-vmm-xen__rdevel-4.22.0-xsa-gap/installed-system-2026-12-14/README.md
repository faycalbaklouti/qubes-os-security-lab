# Xen on an installed R4.4 development system: the patches for XSA-524, 525, 535 and 543 still apply to its source (14 December 2026)

The Xen hypervisor that a Qubes OS R4.4 development install boots is the build the [parent record](../README.md) examined. The patch sets for XSA-524, XSA-525, XSA-535 and XSA-543 still apply cleanly to its prepared source, and its changelog names none of the four. The parent record looked at the package and booted it on its own. Here the running hypervisor of an installed system matched that packaged image.

The audit first reported the four fixes as missing. The re-check classified the finding as a duplicate of the parent record and rated it `bug:low`, and nothing went upstream. The development version has no release yet, and upstream describes its repository as "strictly for testing, without any security or stability guarantee" (QubesOS/qubes-issues#10478). So this record concerns a test package. The parent record explains that the maintainers take advisory fixes through upstream point releases (QubesOS/qubes-vmm-xen#229). Xen 4.22.1 carries the first three and the `stable-4.22` branch all four, so the fixes will probably arrive with a point release.

## What was shown

| Check | Result | Log |
|---|---|---|
| Running build | The build ID that `xl info` reports equals the build ID of the Xen image from `xen-hypervisor-4.22.0-1.18.fc41`. The package verifies clean. | [xsa-running-hypervisor.log](xsa-running-hypervisor.log) |
| Package changelog | Nine of its lines name an advisory, the newest being XSA-523. None names any of the four. | [xsa-running-hypervisor.log](xsa-running-hypervisor.log) |
| Source package | It carries one advisory patch file, for XSA-515. With its 64 patches applied, each of the four advisory patch sets still applies cleanly. | [xsa-srpm-check.log](xsa-srpm-check.log) |
| Older build | The build that was on the ISO, 1.17, gives the same result. | [xsa-srpm-check.log](xsa-srpm-check.log) |
| Again, on a fresh copy | The re-check read the same build ID and changelog from a fresh copy of the system. It downloaded the binary package and the source package of build 1.18 and got the same result. | [live][recheck-live], [binary package][recheck-bin], [source package][recheck-src] |
| Repository and source | Build 1.18 was still the newest in the development repository in the evening of 14 December. The packaging source on `main` has no patch file and no spec line for the four. | [source-checks.log](source-checks.log) |

[recheck-live]: ../../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L7-L35
[recheck-bin]: ../../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/shipped_rpms_srpm_verify.log#L3-L35
[recheck-src]: ../../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/shipped_rpms_srpm_verify.log#L139-L147

The check found that all four patch sets applied to the prepared source. The script labels that result `NOT FIXED`, and here the label means only that the patches applied. That does not rule out an equivalent change elsewhere in the source, and it does not show that the flaw can be reached on this build.

## Setup

Qubes release 4.4.1 (Rdevel) with Xen 4.22.0, installed from the weekly ISO and updated, as the [install record](../../QubesOS__r4.4-devel__install-from-weekly-iso/README.md) describes. The system ran in a KVM virtual machine. KSM was on at the outer host, so this run does not establish timing or memory figures, and none is claimed here.

## How to check a system

In dom0 of a development install:

```sh
rpm -q xen-hypervisor
```

On the two builds checked here, 4.22.0-1.17 and 4.22.0-1.18, all four patch sets applied cleanly to the prepared source. The package changelog cannot settle it for a newer build, because a point release may bring the fixes without naming them. For a newer build, repeat the source check: download the source package and the advisory patches, and run [check-xsa-gap.sh](check-xsa-gap.sh) on them. The sums of the patches used here are in [advisory-patches.SHA256SUMS](advisory-patches.SHA256SUMS).

## What was not tested

- None of the four advisories was exercised against this build.
- An equivalent fix under another name. The source check applies the advisory patches and reads the changelog. It does not search the source for the fixed code.
- AMD hardware. The parent record notes that part of the fixes concerns AMD systems, and this system ran on an Intel host.

## Files

- [xsa-running-r44.sh](xsa-running-r44.sh) produced the first log, inside dom0.
- [xsa-run.sh](xsa-run.sh) and [check-xsa-gap.sh](check-xsa-gap.sh) produced the second, on the lab host.
- [source-checks.sh](source-checks.sh) produced the third.

The logs keep the command output except for two substitutions: lab host names read `lab host` or `<lab-host>`, and internal run names lost their prefix.

Models used: testing by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.
