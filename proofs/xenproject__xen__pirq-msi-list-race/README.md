# Xen MSI list locking in Qubes PCI stub domains

An instrumented Xen run confirmed a locking gap in the MSI list for a PCI device assigned to an HVM qube. A compromised device-model stub domain can submit requests for that device across the Xen boundary, but the interrupt state belongs to Xen.

## Affected source snapshots

| Qubes OS snapshot | Xen source references | Qubes patch for `libxl_pci.c` | Evidence |
| --- | --- | --- | --- |
| 4.4 | `physdev.c:125,561-590`; `msi.c:1278,1295,1313-1314,1355,1410`; `irq.c:2283-2284,2371-2372`; `libxl_pci.c:1427` | `0617` | Source review and instrumented debug Xen 4.22.0 runs |
| 4.3 | `physdev.c:121,528-557`; `msi.c:1295,1313,1331-1332,1373,1428`; `libxl_pci.c:1522` | `0619` | Source review only |

The line numbers refer to the Qubes-patched trees. The cited `libxl_pci.c` code is not in upstream Xen.

## What the debug checks showed

| Check | Result |
| --- | --- |
| Compare the locks held on the two paths | No common lock in 3 of 3 runs |
| Check the lock requirement at `find_msi_entry()` | Xen panicked at the assertion in 3 of 3 runs |

The debug runs kept kernel same-page merging (KSM) off and did not measure race timing. The runs show a locking violation in the instrumented build. They don't establish a use-after-free or show a crash on a stock build. There was no live run on Qubes OS 4.3.

## AI assistance

<details open>
<summary>Models by step</summary>

| Step | Model |
| --- | --- |
| Live verification | Gemini 4 Neon, Gemini 4 Carbon |
| Triage | Gemini 4 Neon, Gemini 4 Carbon |
| Evidence summary | Gemini 4 Neon |
| Source verification | Claude Opus 5.5 |
| Source citation and release verification | GPT-6.3 Astra |
| Issue and proof summary drafting | GPT-6.2 Sol |

</details>

Written with AI assistance: GPT-6.2 Sol drafted from evidence by GPT-6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, and no human checked it by hand.
