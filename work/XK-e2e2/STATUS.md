# Lane XK-e2e2 (took over from XK-e2e) - 12 Dec 2026

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9c59367ef779dc3a476fadacfc69e426e95e919d/proofs/xen__staging-rfc-e2e-2026-12-12/README.md
Kits: kits/<series>/ (patch files with notes below ---, recipients.txt, send.sh). Manifests: JUDGE-QUEUE/items/XKe2e2-xen-*.json

Fixed or added on top of XK-e2e:
- vPIC: XK-e2e stock run (w_vpic2) never ran the race (no UART in the guest config: "Timeout waiting for UART IRQ4");
  its race test also never EOId IRQ4 (Xen poll read returns the bare IRQ number, not 0x80|irq), so IRQ4 stayed in
  service in every run (stock and patched). Fixed test xtf/tests/xke2e-vpic-race2: stock release BUG at vpic.c:169
  in 2/2 runs within a minute; patched 1M iterations clean. The old XK-e2e/proof/01-vpic-poll-lock-1/stock-* files
  are invalid; the patched-dom0.log regression part is valid. superseded-vpic-run1/ holds the dead runs.
  vpic-lab-delay.diff was a lab-only delay build, not used in the proof.
- vCPU time: new XTF test xke2e-vcpu-time-uaf (8-page rotation, late-write check): stock debug FATAL PAGE FAULT in
  update_secondary_system_time via compat_vcpu_op 2/2 runs; patched y/n clean. Release builds: no late write seen.
- gnttab: stock release run added (GNTST_bad_page, no crash).
- VT-d: full-dom0 regression added (iommu=force, rmrr=, HVM guest, no faults) for vtd-debugn/y and stock.
- Kits: Fixes hashes c2e285ea0e6d / 753cb68e6530 verified, all Fixes checked with git cat-file; cover-letter From
  fixed; dmar.h MISRA 20.7 form in place; all kits git am cleanly on fd1959f8f6f5 with --whitespace=error-all.
Side finding (not filed): Xen vPIC poll read returns irq / 0xff instead of the 8259A poll word (bit 7 = pending).
