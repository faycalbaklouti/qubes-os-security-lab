# Page 30, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted with a change: REPLACE "The QEMU that runs in the stubdomain of each HVM qube has memory-safety bugs in its emulated LSI SCSI controller, PCI and USB passthrough...", applied as "Memory-safety bugs affect the emulated LSI SCSI controller, PCI, USB and IGD passthrough in the stubdomain QEMU of HVM qubes, and the Qubes GUI buffer.". Keeps that the QEMU in question runs in the stubdomain of HVM qubes, which the lead must say on its own.
1. Rejected: DELETE "They were found by reading the source, and no complete live impact was shown.". This is the evidence limit of the whole page and belongs in the lead.
2. Rejected: DELETE "No runtime workaround is verified, so the fixes are patches in this repository.". The lead must say what to do; this sentence does.
3. Accepted: REPLACE "The GUI buffer item, if a leak were demonstrated, would leak from the stubdomain toward dom0, not to the guest.".
4. Accepted with a change: REPLACE "They are still worth fixing, because memory corruption inside a stubdomain is the first stage of the boundary between an HVM qube and Xen...", applied as "They are still worth fixing: memory corruption inside a stubdomain is the [first stage of the boundary](#architectural-significance-stage-1-defense-in-depth) between an HVM qube and Xen or dom0.". Keeps "still worth fixing", which the brief asks for, and the boundary wording of the old page instead of "an attack".
5. Accepted: REPLACE "The six findings, as source observations and not verified exploits".
6. Accepted with a change: REPLACE "The hostile review **refuted** guest reachability: this code runs only while dom0 sets up or detaches a passthrough device.", applied as "The hostile review found that guests can't reach this code: it runs only while dom0 sets up or detaches a passthrough device.". Keeps that the hostile review made this finding.
7. Accepted: REPLACE "When a viewer reconnects, the Qubes function `double_buffer_init()` allocates a fresh 8 KiB buffer without freeing the old one or resetti...".
8. Accepted: REPLACE "The older harness in Trace 22 failed to link, and no live vchan leak was demonstrated.".
9. Accepted: REPLACE "A second source-level finding suggests that a qube could make its own stubdomain abort.".
10. Accepted: REPLACE "Like the first finding, this is unplugged at boot on default Linux HVMs.".
11. Accepted: REPLACE "The libusb host backend indexes the interface's alternate settings directly with the value the device reports, without searching the list...".
12. Accepted: REPLACE "Qubes Patch `0017` maps `/dev/mem` with `MAP_ANONYMOUS`, and truncates the ROM's PCI offset to an `unsigned char`. This applies only to o...".
13. Accepted: REPLACE "Files, functions and the exact mechanism of each finding".
14. Accepted: REPLACE "Inside `<qube>-dm` (`sys-net-dm`, `sys-usb-dm`), QEMU runs as `UID 0` in a PV Xen domain with `XSM_DM_PRIV` target privileges.".
15. Accepted: REPLACE "There is still no live run in a Xen stubdomain and no attack from a guest to the host.".
16. Accepted: REPLACE "A separate check asked whether these QEMU bugs could give a guest control of an instruction pointer (`RIP`). It found no path into Xen or...".
17. Accepted: DELETE "After the patches, `104/104` runs and the `-qtest` runs exit `0` with `PC_CONTROLLED = 0`.".
18. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
19. Accepted: DELETE "The earlier patches 13 and 15 are withdrawn, and 14 is a snapshot only.".
20. Accepted: REPLACE "Finding IDs, the fourth-pass review and the ledger (links)".
21. Accepted: REPLACE "The [master ledger of the fourth pass](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) has all findings...".

## Reader

The reader restated the lead. Answer 5 asks for a mapping from each finding to its patch and passing test, especially for the IGD and GUI buffer items, and whether the HIGH rating for non-unplugging HVMs is potential or demonstrated impact. The records give the patches by component (11326c for the LSI controller, 11326d for xen-pt and USB, 11326e for the GUI buffer) but not a per-finding test map, so the mapping is recorded as a follow-up in SUMMARY.md. The HIGH rating is the tracker's source-level rating; the lead and status table already say no complete live impact was shown.

Only cuts were applied after this round, with the rejected or reworded cuts above restoring facts, so no further round was needed.
