1. This is a collection of 20 patches for the QEMU device model shipped with Qubes OS R4.3. Most are upstream backports that fix memory corruption, crashes and hangs in emulated devices. The page explains how to apply them and what the tests established.

2. An HVM qube can crash or corrupt its own QEMU stubdomain through devices present by default. Linux HVMs unplug those devices at boot; other guests may retain access. No escape into dom0 or another qube was demonstrated.

3. The patches correct memory access, DMA cancellation, reset handling and error handling across graphics, storage, USB and other emulated devices. Some cover devices Qubes never creates.

4. The series backports fixes to the QEMU version R4.3 ships. The text explains why the patches weren't submitted upstream or to Qubes, but doesn't explain why fixes for devices Qubes never creates belong in this series.

5. I'd check whether the complete 20-patch stack applies, builds and passes the regression suites. The reported tree and most test results cover only 18 patches. Did the two TRIM failures pass after `0019`? Does `0020` address either remaining USB abort? I'd also want a live HVM boot and normal graphics and disk operations tested before merging into a shipped package.

6. I would have skimmed these sentences:

   - “The 20 patches for R4.3's QEMU `9.0.2` are mostly upstream backports, with 55 `Upstream:` trailers.”
   - “They fix guest-triggered corruption of the stubdomain's heap and grant surface: `std VGA` (`CVE-2026-17516` / `CVE-2026-77913`), `lsi53c895a` (`0009`) and `scsi-disk` (`0010`).”
   - “They also fix the stale BMDMA callback of `piix3-ide` (`0018`), `usb-uas` (`0008`), xHCI and SCSI.”
   - “The round-2 final tree is `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`, assembled independently by two reviews; the first published series gave `3c9186156d7a9970d77e9ff5c9f635fe555c1f51` (`cross-signoff-rounds-1-2-3.md`, Target 3B).”
   - “Since the first published series, ten scenarios went from FAIL to PASS and none from PASS to FAIL.”

7. There is no “Testing and verification” fold. I would read the visible “How they were tested” section and open “Review records” to find out which results cover the final two patches.
