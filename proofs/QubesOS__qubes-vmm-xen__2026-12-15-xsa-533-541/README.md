# Xen advisories of 15 December 2026 on Qubes OS R4.3 and R4.4

Qubes OS lists two of the eight Xen advisories published at 12:00 UTC on 15 December 2026 as affecting default systems: XSA-537 and XSA-538. Between 12:17 and 13:22 UTC that day, the R4.3 packages and the R4.4 development packages lacked both fixes, in their source and in their hypervisor binaries. Qubes OS published [QSB-130][qsb130] later that day, and its Xen 4.19.6-8 package for R4.3 has both fixes. The R4.4 development packages still had neither on 16 December at 01:16 UTC.

XSA-534 and XSA-540 remain unfixed in both releases, but they affect only very large Intel hosts or a non-default boot option. XSA-533, XSA-536, XSA-539 and XSA-541 don't apply to Qubes OS. Nothing was exploited: the results come from the Qubes source trees, the shipped packages and read-only checks of two running R4.3.2 systems.

| Advisory | Who it affects on Qubes OS | Fixed in |
|---|---|---|
| [XSA-537][x537] | Qubes with a PCI device, by default `sys-net` and `sys-usb`, on Intel and AMD | R4.3: Xen 4.19.6-8. R4.4: not yet |
| [XSA-538][x538] | HVM and PVH qubes on AMD and Hygon hosts, with an impact on Qubes OS that QSB-130 calls not fully clear | R4.3: Xen 4.19.6-8. R4.4: not yet |
| [XSA-534][x534] | Only Intel hosts that use XPTI, Xen's Meltdown protection, and have RAM above the 5 TiB boundary | neither release yet |
| [XSA-540][x540] | Only hosts booted with `gnttab=max-ver:2` on the Xen command line | neither release yet |
| [XSA-533][x533] | Nobody: it needs Xenstore in a stub domain, and Qubes OS runs it in dom0 | not needed |
| [XSA-536][x536] | Nobody: Arm only | not needed |
| [XSA-539][x539] | Nobody: it needs a VM Generation ID, which Qubes OS never sets up | not needed |
| [XSA-541][x541] | Nobody: Arm only | not needed |

On 16 December at 01:16 UTC, Xen 4.19.6-8 and 4.19.6-9 were in the R4.3 security-testing and current-testing repositories. The current repository still had 4.19.6-7, which has neither fix. The advisory pages for [XSA-537][adv537], [XSA-538][adv538] and [XSA-534 with XSA-540][adv534] say how to check a system.

## Setup

| What | Version |
|---|---|
| R4.3 source | qubes-vmm-xen `release4.3` at [`9a0e6ec`][q43]: Xen 4.19.6, release 7, 80 patches |
| R4.4 source | qubes-vmm-xen `main` at [`9b0525d`][q44]: Xen 4.22.0, release 1, 64 patches |
| Packages examined | `xen-hypervisor` 4.19.6-5 (R4.3 `current` at the time), 4.19.6-7 (`security-testing`), 4.22.0-1.18 (R4.4 `rdevel/current-testing`); on 16 December also 4.19.6-7, 4.19.6-8 and 4.19.6-9 |
| Bare-metal R4.3.2 | Intel CPU with VT-d and shared EPT tables, KSM off, `xen-hypervisor-4.19.6-7`, `qubes-core-dom0-4.3.53-1`, dom0 kernel 6.18.66-2 |
| Nested R4.3.2 | KSM on at the outer host, `xen-hypervisor-4.19.6-7`, default system qubes |

The audit applied each branch's spec file patches in order to the upstream Xen tag. All 80 and all 64 patches applied ([log 02, lines 321 to 331][l02-build]). Each package's SHA-256 matched the Qubes repository metadata ([log 07][l07]). The sums of 16 December are in [fixed-build-check.log][fbc] and [fix-state-check.log][fsc]. Read-only checks on both systems covered package versions, Xen settings and boot logs, installed files and qube settings. KSM is irrelevant here: no timing or memory figure is claimed.

## How to check

The patch check on the R4.3 source as of 15 December:

```sh
git clone https://github.com/QubesOS/qubes-vmm-xen.git
git -C qubes-vmm-xen checkout 9a0e6ec386ae
git clone --depth 1 --branch RELEASE-4.19.6 https://xenbits.xen.org/git-http/xen.git xen-4.19.6
cd xen-4.19.6
for p in $(sed -n 's/^Patch[0-9]*:[[:space:]]*//p' ../qubes-vmm-xen/xen.spec.in); do
    patch -p1 -s --fuzz=0 < ../qubes-vmm-xen/"$p"
done
curl -sO https://xenbits.xen.org/xsa/xsa537-4.19.patch
git apply --check xsa537-4.19.patch && echo "applies: the fix is missing"
git apply --check -R xsa537-4.19.patch || echo "does not apply in reverse: the fix is not there"
```

These commands ran as written on 16 December and printed both lines ([how-to-check.log][howto]).

To check the binaries, put the R4.3 security-testing RPMs in one directory and run [fixed-build-check.sh](logs/fix-state-2026-12-16/fixed-build-check.sh) there. It needs `rpm2cpio` and the cpio and binutils tools.

## Results

### The fixes are missing from the source

Except for one hunk of XSA-540, every advisory patch applies forward to both Qubes trees and fails in reverse ([re-check log, lines 333 to 351][l02-apply]). The first pass found the same ([xen-patchtest.json](logs/first-pass/xen-patchtest.json)). Upstream has no XSA-533 patch for Xen 4.19, because Xen 4.20 and older aren't vulnerable. The patch for later versions still applies to the R4.3 tree.

That XSA-540 hunk applies neither way. It changes a comment in `map_grant_ref()` that [commit e0a0823ee0][e0a0823], the fix for XSA-517, added. Neither tree has that fix ([tree code][l03-gnt]), and Qubes OS [lists XSA-517][xsapage] as not affecting it. All other hunks apply forward and fail in reverse: 10 of 11 on R4.3 and 9 of 10 on R4.4 ([hunk check](logs/first-pass/xsa540-hunk-check.txt)).

### The shipped binaries confirm it

The XSA-537 fix makes `xenmem_add_to_physmap()` call `iommu_iotlb_flush_all()` instead of making two narrower flushes. The XSA-538 fix adds a check to `p2m_pt_set_entry()`. It returns an error when a guest frame number has bits above bit 35 set, and it compiles to a shift right by `0x24`.

| Package | Build ID | Flush calls in `xenmem_add_to_physmap()` | Shift by `0x24` in `p2m_pt_set_entry()` |
|---|---|---|---|
| 4.19.6-5 (R4.3) | `28e51afa` | 2 × `iommu_iotlb_flush` | none |
| 4.19.6-7 (R4.3) | `0a1946dd` | 2 × `iommu_iotlb_flush` | none |
| 4.22.0-1.18 (R4.4) | `0996e8ad` | 2 × `iommu_iotlb_flush` | none |
| 4.19.6-8 (R4.3) | `9cfd09b8` | 1 × `iommu_iotlb_flush_all` | 1 |
| 4.19.6-9 (R4.3) | `89368653` | 1 × `iommu_iotlb_flush_all` | 1 |

The first three rows are from the 15 December re-check ([log 09][l09] and [log 12][l12-bin]). The last two are from 16 December ([fixed-build-check.log][fbc]), when 4.19.6-7 gave the same result. On the bare-metal host, the hypervisor image in `/boot` has the same SHA-256 and build ID as the one in the 4.19.6-7 package ([log 09][l09-live]). Its running Xen reports the build date of that package, 4 December ([log 06][l06-date]).

### The Qubes defaults that decide who is affected

| Setting | Effect | Evidence |
|---|---|---|
| Qubes OS refuses PCI devices for PVH qubes, with "Can't attach PCI device to VM in pvh mode" | XSA-537 reaches only HVM qubes with PCI devices | [source][d-pci-src], [installed dom0 package][d-pci-live] |
| The installer's Salt states create `sys-net` and `sys-usb` as HVM qubes with the host's network and USB controllers | Both have PCI devices by default | [sys-net][d-net], [sys-usb][d-usb] |
| The device model of each HVM qube runs in its own 64-bit PV stub domain | Such stub domains are the 64-bit PV guests that XSA-534 needs | [log 11][d-stub] |
| Qubes patch 1015 limits grant tables to version 1 | Default hosts are safe from XSA-540; all three builds store `opt_gnttab_max_version = 1`, and `xl info` on both systems lists only `gnttab-v1` | [patch][d-1015], [builds][d-1015-bin], [bare metal][d-v1-bm], [nested][d-v1-nested] |
| Release builds without `CONFIG_BIGMEM` map pages below 5 TiB directly | The mapcache of XSA-534 holds only pages above 5 TiB | [config][d-bigmem], [source 1][d-mapdom], [source 2][d-mapinit], [binary][d-mapbin] |
| Xenstore runs as the `xenstored` daemon in dom0, and the package is built without stub domains | XSA-533 doesn't apply | [spec][d-stubdom0], [bare metal][d-xenstored] |
| The Qubes domain template never asks for a VM Generation ID, and the libxl driver of libvirt has no `genid` strings or symbols | XSA-539 can't be reached | [template][d-genid-xml], [libvirt builds][d-genid-lv] |

On the bare-metal host, Xen ran with XPTI off for dom0 and guests, and its command line doesn't turn XPTI off ([log 06, lines 18 to 21][l06-xpti]). Xen chooses that by default on CPUs that aren't vulnerable to Meltdown.

### What the re-check corrected

The first pass said that XSA-537 reaches "any HVM or PVH qube with PCI devices". Qubes OS doesn't give PCI devices to PVH qubes, so the re-check narrowed it to HVM qubes with PCI devices. The first pass also missed the advisory's second path, `XEN_DMOP_relocate_memory`. The device model in the stub domain of such a qube uses it ([log 12, lines 143 to 195][l12-dmop]). The first pass marked the findings as reproduced, but only the missing fixes were verified. No advisory was exercised.

### Fix state on 16 December 2026

Qubes OS added both patches to the R4.3 branch in [commit 6891a9a][c6891a9] and released them as 4.19.6-8. Version 4.19.6-9 added XSA-552. The R4.4 branch remained at `9b0525d`, and 4.22.0-1.18 was still its newest development build ([fix-state-check.log][fsc]). The Qubes [XSA tracker][xsapage] marks XSA-537 and XSA-538 "Yes | QSB-130" and the other six "No". Xen has the four fixes that matter here on `staging` and on the staging branches for 4.19 to 4.22 ([log 02, lines 24 to 120][l02-commits]).

## What was not tested

- No advisory was exercised, and no proof of concept was produced. The impact comes from the Xen advisories and QSB-130.
- No AMD or Hygon host was available, so the XSA-538 code didn't run. QSB-130 says that the impact of XSA-538 on the Qubes OS configuration "is not fully clear".
- No host had RAM above the 5 TiB boundary, and no host was booted with `gnttab=max-ver:2`. Those cases come from the advisories, the source and the build configuration.
- The fixed packages 4.19.6-8 and 4.19.6-9 were inspected, not installed or booted.
- `sys-net` and `sys-usb` with real PCI devices weren't seen running. The bare-metal host has no such qubes, and on the nested system they have no PCI devices ([log 06, lines 75 to 86][l06-qubes]). Their default setup comes from the Salt states and from QSB-130.
- This audit checked only the R4.4 source, package and binary. No R4.4 system ran. The [earlier installed-system record][r44installed] shows R4.4 booting the same build.
- XSA-552 came out at 19:21 UTC on 15 December, after this audit ([fix-state-check.log][fsc]). [QSB-131][qsb131] covers it, and the [record of our Xen kits][kits] has our runs of that bug.

## Files

- `logs/first-pass/`: the first pass on 15 December, 12:17 to 12:48 UTC. It holds the advisory checksums, the patch checks, the package lists from the Qubes repositories, the bare-metal check, the Qubes security pages and the Xen commits checked for qubes-issues#11325.
- `logs/re-check/`: the re-check on 15 December, 12:56 to 13:22 UTC, numbered in the order it ran. Log 04 ends with a script error. Log 05 repeats that step.
- `logs/fix-state-2026-12-16/`: the binary check of 4.19.6-7, 4.19.6-8 and 4.19.6-9, and the repositories, branches, bulletins and XSA tracker as of 16 December. It also has the dom0 commands of the advisory pages, run read-only on the bare-metal host, and the scripts that produced these logs.
- `scripts/`: the scripts behind the first-pass and re-check logs, where they were kept.

The logs keep the command output with a few substitutions. Lab host names read as roles, such as `build-host` and `baremetal-r4.3-dom0`. Work directories read `./work` and similar. Six test qubes on the nested system read `lab-qube-1` to `lab-qube-6`, and internal run names were replaced. In the first pass, `earlier-record/xsa-running-hypervisor.log` is [this log of the earlier record][r44log].

[qsb130]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt
[qsb131]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt
[xsapage]: https://www.qubes-os.org/security/xsa/
[x533]: https://xenbits.xen.org/xsa/advisory-533.html
[x534]: https://xenbits.xen.org/xsa/advisory-534.html
[x536]: https://xenbits.xen.org/xsa/advisory-536.html
[x537]: https://xenbits.xen.org/xsa/advisory-537.html
[x538]: https://xenbits.xen.org/xsa/advisory-538.html
[x539]: https://xenbits.xen.org/xsa/advisory-539.html
[x540]: https://xenbits.xen.org/xsa/advisory-540.html
[x541]: https://xenbits.xen.org/xsa/advisory-541.html
[q43]: https://github.com/QubesOS/qubes-vmm-xen/tree/9a0e6ec386ae5e0960a63c665147bf8c67abe0b7
[q44]: https://github.com/QubesOS/qubes-vmm-xen/tree/9b0525df4bcc56954bce94730ff4021fa9b9393a
[c6891a9]: https://github.com/QubesOS/qubes-vmm-xen/commit/6891a9ae88b5d0a6bcb9499d7ec200b9ad457b25
[e0a0823]: https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=e0a0823ee0a97f7e3c43dd7307b008eeb6120cbf
[adv537]: ../../advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md
[adv538]: ../../advisories/02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md
[adv534]: ../../advisories/02-outside-threat-model-worth-fixing/82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md
[r44installed]: ../QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/installed-system-2026-12-14/README.md
[r44log]: ../QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/installed-system-2026-12-14/xsa-running-hypervisor.log
[kits]: ../xenproject__xen__kits-2026-12-15/README.md
[fbc]: logs/fix-state-2026-12-16/fixed-build-check.log
[howto]: logs/fix-state-2026-12-16/how-to-check.log
[fsc]: logs/fix-state-2026-12-16/fix-state-check.log
[l02-build]: logs/re-check/02-verify-trees.txt#L321-L331
[l02-apply]: logs/re-check/02-verify-trees.txt#L333-L351
[l02-commits]: logs/re-check/02-verify-trees.txt#L24-L120
[l03-gnt]: logs/re-check/03-inspect-code.txt#L903-L944
[l06-date]: logs/re-check/06-live-and-qubes-repos.txt#L19
[l06-xpti]: logs/re-check/06-live-and-qubes-repos.txt#L18-L21
[l06-qubes]: logs/re-check/06-live-and-qubes-repos.txt#L75-L86
[l07]: logs/re-check/07-shipped-binaries.txt
[l09]: logs/re-check/09-binary-disasm.txt
[l09-live]: logs/re-check/09-binary-disasm.txt#L386-L392
[l12-bin]: logs/re-check/12-final-freshness-and-checks.txt#L135-L141
[l12-dmop]: logs/re-check/12-final-freshness-and-checks.txt#L143-L195
[d-pci-src]: logs/re-check/08-qubes-xml-and-defaults.txt#L287
[d-pci-live]: logs/re-check/12-final-freshness-and-checks.txt#L196-L209
[d-net]: logs/re-check/08-qubes-xml-and-defaults.txt#L346-L352
[d-usb]: logs/re-check/08-qubes-xml-and-defaults.txt#L430-L434
[d-stub]: logs/re-check/11-stubdom-and-freshness.txt
[d-1015]: logs/re-check/02-verify-trees.txt#L152-L157
[d-1015-bin]: logs/re-check/09-binary-disasm.txt
[d-v1-bm]: logs/re-check/06-live-and-qubes-repos.txt#L15
[d-v1-nested]: logs/re-check/06-live-and-qubes-repos.txt#L55
[d-bigmem]: logs/re-check/02-verify-trees.txt#L159-L161
[d-mapdom]: logs/re-check/03-inspect-code.txt#L717-L738
[d-mapinit]: logs/re-check/05-verify-remaining.txt#L1-L50
[d-mapbin]: logs/re-check/12-final-freshness-and-checks.txt#L46-L60
[d-stubdom0]: logs/re-check/02-verify-trees.txt#L149
[d-xenstored]: logs/re-check/06-live-and-qubes-repos.txt#L32-L34
[d-genid-xml]: logs/re-check/12-final-freshness-and-checks.txt#L196-L213
[d-genid-lv]: logs/re-check/07-shipped-binaries.txt

Models used: finding and first checks by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, the 16 December checks and this text by Claude Opus 5.5.
