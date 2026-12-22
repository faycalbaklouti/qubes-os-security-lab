# Handoff checks

Tracker base: `e90f60344971f3323b665643182490cb6e446593`

Base tree: `860dbf235a86101a08296e56792b99d97449c982`

The four proof paths do not exist at the base. There are no before pages or before screenshots. The renders cover the new pages only.

| Page | Verbatim log lines or diagnostic checks | Render check | Style |
| --- | --- | --- | --- |
| AMD IOMMU | 4 exact lines | Pass | 0 failures, 1 warning |
| Guest console timestamps | 12 exact lines | Pass | 0 failures, 1 warning |
| MSI-X PBA | 5 fragment checks | Pass | 0 failures, 1 warning |
| Pinned cache attributes | 12 fragment/count checks | Pass | 0 failures, 1 warning |

Each page yields one `W11 identifier_density` warning on its test-environment line. The Xen release tag, packaging repository and packaging revision stay together so each standalone page identifies its exact build. No issue titles were prepared or checked.

Desktop and phone renders were visually inspected in light and dark themes. The renderer's open-details screenshots are identical to the closed ones because the pages link to companion text files instead of folding long log blocks.

`git diff --cached --check` passed. The patch lists exactly the eight additions in `FILES.txt`. The lab tracker accepted `git apply --cached --check` against a disposable index at the exact base. None of the eight paths matched a tracker ignore rule. The text scan found no lab hostnames, IP addresses, instance or boot IDs, credentials, device recipes, write probes, or address values.
