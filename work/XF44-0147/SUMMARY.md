# XF44-0147 summary: chunk X44-0147, xen/arch/x86/msi.c:1-1443 (r44)

## Counts

| Functions | Clean | Lead | Unreachable | Not built |
|---:|---:|---:|---:|---:|
| 46 | 29 | 7 | 10 | 0 |

`ledger_check.py X44-0147 LEDGER.tsv` prints `OK X44-0147 rows=46` on aws2 and on the lab host. Each row was appended right after the function was read; LEDGER.times has the time of each.

## Leads by confidence

| Lead | Site | Status | Defect | Trigger |
|---|---|---|---|---|
| 01 | msi.c:425 `guest_mask_msi_irq` NULL `msi_desc` for a GSI pirq bound/unbound as PT_IRQ_TYPE_MSI | duplicate of EXP-U39 finding-04 (reproduced) | high | medium |
| 02 | msi.c:608 `msi_capability_init` with MULTI_MSI nvec 0 via explicit pirq | duplicate of EXP-U39 finding-03 (reproduced) | high | medium |
| 03 | msi.c:564 `msi_free_irq` frees a descriptor RCU readers still walk | duplicate of H3 p1-0013 / EXP-U55 finding-08 | high | low |
| 04 | msi.c:332 `msi_set_mask_bit` per-device RMW under per-vector lock | new | medium | low |
| 05 | msi.c:775 `msix_capability_init` leaves `host_maskall` set on errors | duplicate of EXP-U39 finding-07 | medium | low |
| 06 | msi.c:1313 `pci_msi_conf_write_intercept` bool from shifted mask word | new | medium | low |
| 07 | msi.c:141 `memory_decoded` uses PF PCI_COMMAND for VFs | new | low | low |

Nothing is queued: no new lead meets the security claim bar, and non-security submissions are stopped. 04 and 06 are candidates for a tracker note after a lab check. dom0-only bug noted: `pci_prepare_msix` NULL `pdev->msix` (msi.c:1168).

## Models

| Step | Model (from this session's transcript) |
|---|---|
| Setup, metadata, ledger rows 1-17 (`msix_fixmap_alloc` to `unmask_msi_irq`), leads 07 and 04 | ai-gateway/gemini/gemini-4-carbon (refusal/failure fallback from the configured ai-gateway/gemini/gemini-4-neon) |
| Ledger rows 18-46 (`guest_mask_msi_irq` to `early_msi_init`), leads 01, 02, 03, 05, 06, variant and duplicate searches, CHECKLIST.md, FINDINGS.md, SUMMARY.md | ai-gateway-anthropic/claude-opus-5-5 (fallback after gemini-4-carbon failed) |

No code, patch or submitted text was written. Skills loaded: clear-human-communication (02:38 UTC); the code and description skills were not needed because nothing is prepared for submission. style-check was not run: these files are internal lane notes, not texts to post.

## Not done

No lab test (source review only, as the brief says). The QEMU/pciback relay of MSI mask writes (lead 06) and whether QEMU's ordering prevents the MSI-X interleaving (lead 04) were not established.
