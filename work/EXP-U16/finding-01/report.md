# finding-01: `qubes-vmm-xen` `main` (R4.4 development builds) lacks four XSA fixes that R4.3 already ships

The Xen 4.22.0 builds that Qubes publishes for the R4.4 development line (`rdevel`) do not contain the fixes for XSA-524, XSA-525, XSA-535 and XSA-543. Qubes' own XSA tracker marks all four as affecting Qubes (QSB-123, QSB-125, QSB-126), and the R4.3 packages carry them. Anyone running the `rdevel` dom0 packages runs a hypervisor that is open to those four advisories. R4.3 users are not affected.

Recommended handling: `tracker-only`. This is a gap in Qubes' packaging, not a new vulnerability. R4.4 is unreleased, the QSBs only list R4.3 packages, and Qubes maintainers have asked us not to send XSA-pull PRs for `qubes-vmm-xen` `main` (`qubes-vmm-xen#229` and `#230`). No public text is planned.

## What is wrong

`release4.3` (Xen 4.19.6, what R4.3 ships) applies the upstream patches as `0503` to `0510`. `main` (Xen 4.22.0-1) carries `0500-xsa515` and the two XSA-523 patches, and nothing after that. The 4.22.0 release tarball does not contain the four fixes either, so every `main` build ships without them. The last code change on `main` is the XSA-523 commit `40e279ec` (3 Nov); since then it only got a README merge and an Arch Linux build-dependency change (`9b0525d`, 8 Dec).

| XSA | What upstream says it fixes | Qubes tracker | R4.3 (`release4.3`) | `main` / `rdevel` 4.22.0-1.18 |
|---|---|---|---|---|
| 524 | AMD IOMMU reads past the device table | Yes, QSB-123 | `0503` | missing |
| 525 | Transient scheduler attacks on Zen5 (TSA-SQ/L1 extension, TSA-Fill) | Yes, QSB-123 | `0504`-`0506` | missing |
| 535 | p2m removal frees a page before the TLB flush | Yes, QSB-125 | `0507`-`0509` | missing |
| 543 | HVM/PVH grant unmap does not check the mapping type | Yes, QSB-126 | `0510` | missing |

All four are in `xen-4.19.6-7`, the version R4.3.2 runs (checked on two bare-metal R4.3.2 hosts).

The packages are published. `https://yum.qubes-os.org/rdevel/current-testing/host/fc41/rpm/` has `xen-4.22.0-1.16`, `-1.17` and `-1.18`; `1.18` was still the newest build on 12 Dec 2026 at 23:47 UTC.

The other recent advisories are not a gap. XSA-542 and XSA-548 to XSA-551 are missing from both branches, but Qubes' tracker marks each of them "No" (not affecting Qubes), so leaving them out is the maintainers' call.

## Who is affected

Only people running the R4.4 development dom0 packages from `rdevel` `current-testing`. On such a system any HVM or PVH qube can use the four public advisories against Xen 4.22. The impact is as described by upstream and by the QSBs; we did not demonstrate it.

## Evidence (tier: shipped SRPM source and hypervisor build; no boot, no exploit)

`poc/check-xsa-gap.sh` unpacks the published SRPM, applies its 64 spec patches in spec order, and then tests each XSA patch set. A set that reverse-applies counts as present. A set that forward-applies cleanly counts as missing. The `poc/xsa/*.patch` files are the upstream advisory patches; their sums in `poc/xsa/SHA256SUMS` match the sums printed in the advisories (compared as text, PGP signatures not checked). The SRPM itself is not stored here; `poc/INPUTS.txt` has its URL and sha256.

Before (shipped `xen-4.22.0-1.18.fc41.src.rpm`, `poc/before.txt`, aws3, boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, 12 Dec 2026 23:47 UTC):

```
SRPM: xen-4.22.0-1.18.fc41.src.rpm sha256 ab521a378b40a57cb6479e2d3696fd34f66df8d9eb77c8603a3adfddddb3e90b
applied 64 patches from the SRPM spec, in spec order
XSA status of the source:
  XSA-524 (xsa524.patch): NOT FIXED (fix applies cleanly, so it is missing)
  XSA-525 (xsa525-1..3): NOT FIXED (fix applies cleanly, so it is missing)
  XSA-535 (xsa535-1..3): NOT FIXED (fix applies cleanly, so it is missing)
  XSA-543 (xsa543.patch): NOT FIXED (fix applies cleanly, so it is missing)
```

After (same SRPM plus the 8 patch files the proposed commit adds, `poc/after.txt`):

```
XSA status of the source:
  XSA-524 (xsa524.patch): FIXED (fix is in the tree)
  XSA-525 (xsa525-1..3): FIXED (fix is in the tree)
  XSA-535 (xsa535-1..3): FIXED (fix is in the tree)
  XSA-543 (xsa543.patch): FIXED (fix is in the tree)
```

Build check (`poc/build.txt`): the hypervisor builds from the SRPM with Qubes' own `config`, before and after, with the same 2 compiler warnings in both builds.

```
$ ./build-hyp.sh xen-4.22.0-1.18.fc41.src.rpm   # before
BUILD OK: 1156712 xen/xen.gz
compiler warnings: 2
$ ./build-hyp.sh xen-4.22.0-1.18.fc41.src.rpm post-patches/05*.patch   # after
BUILD OK: 1156551 xen/xen.gz
compiler warnings: 2
```

Not tested: no Xen 4.22 boot, no guest run, no exploit for any of the four XSAs. The post-fix tree was compiled but not booted.

## Fix

`patch/qubes-vmm-xen-main-apply-xsa524-525-535-543.patch` is one commit for `main`. It adds `0503-xsa524.patch`, `0504`-`0506` (the xen-unstable XSA-525 set, which applies to 4.22.0 unchanged), `0507`-`0509-xsa535-*` and `0510-xsa543.patch`, and lists them in the spec's security block with the numbers R4.3 uses. `git apply --check` is clean on `main` `9b0525d` (`patch/apply-check.txt`).

## Duplicate check

No qubes-issues ticket, `qubes-vmm-xen` PR or tracker entry mentions the `main` gap (searched 12 Dec 2026: GitHub search for the four XSA numbers in `org:QubesOS`, tracker grep for `rdevel`, `4.22.0-1.18` and XSA-52x/53x/54x next to `main` or `4.22`). The only hits for these XSAs in `QubesOS/*` are the R4.3 `updates-status` tickets.

## Reproduce

```
curl -LO https://yum.qubes-os.org/rdevel/current-testing/host/fc41/rpm/xen-4.22.0-1.18.fc41.src.rpm
./check-xsa-gap.sh xen-4.22.0-1.18.fc41.src.rpm xsa                        # before
./check-xsa-gap.sh xen-4.22.0-1.18.fc41.src.rpm xsa post-patches/05*.patch # after
```
