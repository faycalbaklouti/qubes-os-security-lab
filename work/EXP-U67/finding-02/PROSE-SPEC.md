# PROSE-SPEC: EXP-U67-02 (Internal Handoff to Claude Writer Lane)

**INTERNAL SPEC ONLY (authored by Gemini 4 Neon).** Do NOT post or publish verbatim. Wait for independent Claude Opus 5.5 verification (`EXP-U67-ver`) first.

- **Target channel (user decision, 17 Dec, if verifier confirms security classification):** `security@xenproject.org` alone (no Cc line, no attached/inline patch per Stefano Stabellini 15 Dec steer), stating explicitly that there is no embargo and our finding and tracker are public. If `EXP-U67-ver` judges it tracker-only / non-security due to the `libxl` normal-path mitigation, keep as a tracker note only (per 14 Dec non-security stop).
- **Suggested subject:** `xen/domain: gnttab_release_mappings() runs before pci_release_devices() and iommu_free_pgtables() during domain_kill()`
- **Four security grounds to lead with:**
  - Attacker: a dying guest domain with an assigned PCI device and active writable foreign grant mappings; controls device DMA (which continues after `domain_pause()`) and maptrack/evtchn teardown duration.
  - Boundary: dying PCI-passthrough domain -> granting victim domain or Xen heap consumer (DMA use-after-free).
  - Precondition: `domain_kill()` executes while a PCI device is still assigned to the dying domain (direct `xc_domain_destroy()` or `libxl` after a failed `xc_deassign_device()`, whose error `libxl_pci.c:2352` unconditionally overwrites with `rc = 0`). Affects all current Xen branches (`4.19.6-9`, `4.22.0`, `stable-4.22`, `staging`), x86 and Arm.
  - Evidence: fill from `EXP-U67-ver` verification result (this lane established the exact source & git-history proof from commit `b1ee10be5625` onward).
- **Fix in words (no patch):** Detach/quarantine PCI devices (`pci_release_devices()`) and tear down IOMMU page tables (`iommu_free_pgtables()`) in `domain_teardown()` strictly before `PROG_gnttab_mappings` calls `gnttab_release_mappings()`, and stop `libxl_pci.c:pci_remove_detached()` from swallowing `xc_deassign_device()` failures.
- **Model disclosure:** Include exact per-step model list from `EXP-U67` + `EXP-U67-ver` + Claude writer lane.
