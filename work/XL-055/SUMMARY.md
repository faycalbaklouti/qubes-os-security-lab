# XL-055 Summary

All three leads from `R/XV-R01/VERIFY.md` (`X44-0147R-02`, `X44-0147R-04`, `X44-0147R-06`) reproduced in live nested KVM `xen44` (`Xen 4.22.0` + Qubes `main` patches) VT-d VMs on `aws` (`ksm/run=0` on both L0 host and every dom0 boot, QEMU `mem-merge=off`). No fix was written, and all temporary VMs and scratch files (`/tmp/xl055-vm`) were removed.

## Verdicts

| Lead | Verdict | Runs | Normal-use check | Evidence tier |
|---|---|---|---|---|
| `X44-0147R-02` | `reproduced` | 3/3 Phase A lock-state logs + 3/3 Phase B `find_msi_entry()` `ASSERT` (`xen44` debug) | HVM `xhci_hcd` on `00:05.0` delivered 30 MSI-X interrupts via QMP `usb-tablet` + `restore_msi` `rc=0` | Live lock-invariant check on instrumented `xen44` debug (no uninstrumented crash race run) |
| `X44-0147R-04` | `reproduced` | 3/3 on stock `xen44` release (`WARNINGS_COUNT=0`, `MSIX=800f`, `VECTOR_CTRL=0`, live VT-d `INTR-REMAP` fault) + `xen-pciback` reachability run | HVM `xhci_hcd` delivered 30 MSI-X interrupts, decode-ON unmap set `VECTOR_CTRL=1`, XSA-237 baseline (`MASKALL=0`) logged warning and forced `MSIX=c00f` | Live pre-fix reproduction on unmodified stock `xen44` release with VT-d; `PCI_COMMAND_MEMORY` clearing in defect runs used dom0 `setpci` (`xen-pciback` reachability tested separately) |
| `X44-0147R-06` | `reproduced` | 3/3 stock `xen44` debug (`ASSERT` at `msi.c:1373`) + 3/3 stock `xen44` release (Subcase A `MSI=0081 MSIX=8004` clearing `MASKALL`; Subcase B `Xen BUG at msi.c:1404`) | HVM `msix_only` `restore_msi` succeeded (`rc=0`, `MSI=0080 MSIX=8004`) with decode ON and returned `-ENXIO` cleanly with decode OFF on both debug and release | Live pre-fix reproduction on unmodified stock `xen44` debug and release via HVM guest + stock `qemu-xen-4.22.0` + dom0 `PHYSDEVOP_restore_msi` |

## Key Open Questions Settled for Downstream Fix/Triage Lanes

- `X44-0147R-04` / `X44-0147R-06` `xen-pciback` reachability (`logs/x04-pciback-reach.log`): under default `permissive=0, allow_interrupt_control=1`, a PV64 `xen-pcifront` domain can toggle `PCI_MSIX_FLAGS_MASKALL` (preserving read-only Table Size bits) and can write `PMCSR D3hot -> D0`, cannot clear `PCI_COMMAND_MEMORY` via `PCI_COMMAND=0000` (`pci_disable_device` clears only `BusMaster`) or PCIe FLR (read-only). Under `permissive=1`, PCIe FLR on `igb` (`00:06.0`, `FLReset+`) clears `PCI_COMMAND` to `0x0000`.
- `X44-0147R-06` QEMU reachability: an ordinary HVM guest enabling MSI then MSI-X through stock `qemu-xen-4.22.0` creates the mixed `pdev->msi_list` (`MSI` + `MSI-X`) without compromising the stub domain.

## Models Used (from session transcript)

From `$PI_SESSION_FILE` (`2026-12-21T19-44-46-405Z_01a29a22-9145-7cfa-8712-3efea49a055c.jsonl`, completed assistant turns only):

- Planning, source inspection (`VERIFY.md`, `FINDINGS.md`, `msi.c`, `physdev.c`, `pci.c`, `irq.c`, `xen_pt_config_init.c`, `xen-pciback.ko`), test script authoring, `X44-0147R-06`, `X44-0147R-04`, and `X44-0147R-02` live lab execution, lab cleanup, and deliverable writing (`LAB.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (57 completed turns).
- Transient fallback turns during `X44-0147R-04` log inspection, `r44` `libxl_pci.c`/`irq.c`/`asm/msi.h` reads, and loading `clear-human-communication` / `qubes-description-quality`: `ai-gateway/gemini/gemini-4-carbon` (9 completed turns).
- Transient failed/declined fallback attempts that produced no completed output: `ai-gateway/gemini/gemini-4-neon` (8 errors), `ai-gateway/gemini/gemini-4-carbon` (5 errors), `ai-gateway-anthropic/claude-opus-5-5` (26 errors), `anthropic/claude-opus-5-5` (12 errors).
