# EXP-U16 finding 01 on the running R4.4 hypervisor: XSA-524, 525, 535, 543

**Result: the fixes for XSA-524, XSA-525, XSA-535 and XSA-543 are not in the Xen that the R4.4 development
packages install and run.** The lab runs `xen-hypervisor-4.22.0-1.18.fc41`, the newest build in
`rdevel/current-testing` (no newer one after the update, `qubes-dom0-update --check-only`: no updates). Its package
changelog names no fix for any of the four, its source RPM carries `0500-xsa515.patch` as its only XSA patch file,
and each advisory patch still applies cleanly on top of the SRPM's 64 patches, so the fixes are missing in the
built source. Qubes R4.3 ships them (`xen-4.19.6-7`: XSA-543 as QSB-126; see EXP-U16 for the per-XSA R4.3 status).

| Check | Result | Evidence |
|---|---|---|
| Running build | Xen 4.22.0; build ID of the running hypervisor = build ID of `/boot/xen-4.22.0.gz` from `xen-hypervisor-4.22.0-1.18.fc41` (signed by the devel host key `c7abbe591cbe626c`) | `xsa-running-hypervisor.log` |
| Package changelog | XSA lines: 523, 515, 50[0567], 491, 490, 488, 480, 471, 469; none for 524/525/535/543 | `xsa-running-hypervisor.log` |
| SRPM patch list | `xen-4.22.0-1.18.fc41.src.rpm` (sha256 `ab521a37...`), XSA patch files: `0500-xsa515.patch` only | `xsa-srpm-check.log` |
| Patch-applies test | after the 64 spec patches in order, `xsa524.patch`, `xsa525-1..3`, `xsa535-1..3`, `xsa543.patch` each apply cleanly: NOT FIXED | `xsa-srpm-check.log` |
| Same for the ISO's build | `xen-4.22.0-1.17.fc41` (on the ISO, ran until the update): same four NOT FIXED | `xsa-srpm-check.log` |
| Source | `qubes-vmm-xen` `main` `9b0525d` (8 Dec) is the 1.18 build (top changelog entry); no XSA patch added since `40e279e` "Apply XSA-523 patches" (3 Nov) | `xsa-running-hypervisor.log`, `git log` in EXP-U16 |

The advisory patches in `xsa/xsa/` match the sums printed in the advisories (`xsa/xsa/SHA256SUMS`, checked OK in the
log). Scripts: `xsa/check-xsa-gap.sh` (from EXP-U16), `xsa-run.sh`, `xsa-running-r44.sh`.

What this means: the R4.4 development packages are behind R4.3 on these four Xen fixes. R4.4 is not released and
the devel repository is documented as test-only without security support (QubesOS/qubes-issues#10478), so this
affects testers and whoever builds R4.4 from `main`, not R4.3 users. It is a packaging state, not a new
vulnerability; EXP-U16 already reported it from source, and this run confirms it on the installed, running build.
