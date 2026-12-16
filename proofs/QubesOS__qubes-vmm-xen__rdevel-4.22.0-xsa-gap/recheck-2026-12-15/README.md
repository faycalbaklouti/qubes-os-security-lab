# R4.4 development Xen on 15 and 16 December 2026: the same build, still without the four fixes

On 16 December 2026 at 01:16 UTC, the R4.4 development repository still offered the same Xen build that the [parent record](../README.md) examined. The build is `xen-hypervisor-4.22.0-1.18`, from qubes-vmm-xen `main`, unchanged since 8 December. So the parent record's result still holds: this build lacks the fixes for XSA-524, XSA-525, XSA-535 and XSA-543, which R4.3 has. It also lacks the fixes for XSA-537 and XSA-538 of 15 December ([record of that day's advisories][xsa15]).

The audit confirmed the known `bug:low` finding and sent nothing. The development repository is "strictly for testing, without any security or stability guarantee" ([QubesOS/qubes-issues#10478][i10478]). The maintainers take advisory fixes into `main` through Xen point releases, as the parent record explains.

## What was shown

| Check | Result | Log |
|---|---|---|
| Same package | The `xen-hypervisor-4.22.0-1.18.fc41` RPM downloaded on 15 December has SHA-256 `c6203f00…e456`, the sum that the parent record lists. | [log 07][log07] |
| Newest build | 4.22.0-1.18 was still the newest in `rdevel/current-testing` on 16 December, and `main` was still at `9b0525d`. | [fix-state-check.log][fixstate] |
| Running build | An installed R4.4 system boots this build: its build ID `0996e8ad…` matches the package. | [earlier record][installed], [log 09][log09] |
| Patch sets, first pass | On the R4.4 source tree, the patch sets for all four advisories apply forward and fail in reverse. | [patch-apply-recheck.txt](patch-apply-recheck.txt) |
| Patch sets, re-check | One by one, `xsa524.patch`, `xsa525-1.patch`, `xsa525-2.patch`, `xsa535-1.patch` to `xsa535-3.patch` and `xsa543.patch` apply forward and fail in reverse. As series, XSA-535 and XSA-543 apply, while the XSA-524 and XSA-525 series stop at `iommu_init.c:80` and `spec_ctrl.c:2265`. | [log 05][log05], [log 10][log10] |

The re-check's summary says all four series apply in sequence, but its log shows XSA-524 and XSA-525 failing. The XSA-524 series ends with a follow-up fix, `xsa524-fix.patch`. The current [XSA-524 patch][x524] already contains that follow-up, so that failure is expected. The XSA-525 failure wasn't investigated. The conclusion rests on the parent record's binary check of the unchanged build, which doesn't depend on patch series: for XSA-525, the shipped `xen-syms-4.22.0` lacks the `TSA_FILL_NO` strings that the patched build has.

## How to check a system

In dom0 of a development install:

```sh
rpm -q xen-hypervisor
xl info | grep build_id
```

`xen-hypervisor-4.22.0-1.18.fc41` with build ID `0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5` is the build examined here. For a newer build, the [installed-system record][installed] explains how to repeat the source check.

## What was not tested

- No R4.4 system ran in this audit. The boot evidence is from the earlier record.
- None of the six advisories was exercised against this build.
- AMD hardware, which part of XSA-524, XSA-525 and XSA-538 concerns.

## Files

- [patch-apply-recheck.txt](patch-apply-recheck.txt): the first pass on 15 December at 12:48 UTC, after checking the SHA-256 of each advisory patch. It also covers the R4.3 tree, where XSA-524, XSA-535 and XSA-543 apply in reverse because R4.3 has them.
- The re-check logs and the 16 December checks are in the [record of the 15 December advisories][xsa15].

Only the lab hostname changed in the output, to `build-host`.

[xsa15]: ../../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md
[x524]: https://xenbits.xen.org/xsa/xsa524.patch
[i10478]: https://github.com/QubesOS/qubes-issues/issues/10478
[installed]: ../installed-system-2026-12-14/README.md
[log05]: ../../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/05-verify-remaining.txt#L190-L236
[log07]: ../../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/07-shipped-binaries.txt
[log09]: ../../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/09-binary-disasm.txt#L260-L261
[log10]: ../../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/10-final-checks.txt#L92-L104
[fixstate]: ../../QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/fix-state-check.log

Models used: first checks by Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, the 16 December check and this text by Claude Opus 5.5.
