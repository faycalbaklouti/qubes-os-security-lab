1. This is an index and deployment guide for 18 patches to the Qubes OS 4.3.2 Xen, xenstored, QEMU and GUI code. It explains which fixes are already available upstream, which patches to apply together and where to find the test results.

2. Xen can leave a freed host page mapped, allowing reads and writes across domains. This compromises isolation for users running affected Xen configurations. The page doesn't say which guest configurations can trigger it. Several other entries name the affected code without explaining what users experience.

3. The patches address memory safety, access permissions, resource accounting and device emulation bugs. The guide identifies patches to skip on Xen 4.19.6-7, required companion patches and the order for applying later series.

4. Several upstream fixes haven't reached the targeted Qubes packages. The guide recommends upstream fixes where they cover more cases or avoid compatibility problems. It also explains why the xenstored fix needs three companion patches.

5. I'd check whether the instruction to apply all 11 remaining Xen and xenstored patches includes `11327-07`, despite the warning that it may break device models. I'd also check which patches were tested on a running system and where the build results for xenstored and both GUI buffer implementations are recorded. The listed binaries don't establish that coverage.

6. I skimmed these sentences:

   > This audit closed both bundled issues: qubes-issues#11326 (the QEMU and `double-buffer.c` items) on 4 December 2026 without a maintainer reaction, and qubes-issues#11327 (the Xen and `xenstored` items) as not planned.

   > Of these, 11 cover the Xen hypervisor, 1 C `xenstored` and 6 QEMU 9.0.2 / `double-buffer.c`.

   > Then apply `../saturation/s1-xen-boot/`: `20` patches for the R4.3 `Patch 1011` `domctl_lock` leak, the Ring -1 heap out-of-bounds bit write in `bind_pt_irq`, `x86_emulate`, VT-d, `libelf`, `lz4`, `libxenguest`, `pvgrub2` and `grub2` (`37-MEDIUM`).

   > Finally apply `../post-saturation/p1-xen-419/`: `19` patches, `0001`–`0019`, including `0012` for the HVM crash on a straddling vIO-APIC MMIO access in Trace 40 and the required `11327` `xenstored` companions `0010`, `0017` and `0018` (`45-MEDIUM`).

   > For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` patches and `11326e` (`double-buffer`) with `../saturation/s2-qemu-stubdom/` (`8` patches, refreshed on 5 December 2026 for strict `git am --whitespace=error`; `38-MEDIUM`) and `../post-saturation/p3-qemu-902/` (`20` patches, `0001`–`0020`, for the `std VGA` CVEs, the stale BMDMA callback of `piix3-ide`, `usb-uas`, xHCI and SCSI; `46-MEDIUM`).

7. There is no collapsed section titled “Testing and verification.” I'd open “Build and sanitizer logs by patch” to check the coverage behind the claim that all 18 patches built cleanly. I'd also follow Traces 32 and 33 to distinguish live testing from sanitizer results.
