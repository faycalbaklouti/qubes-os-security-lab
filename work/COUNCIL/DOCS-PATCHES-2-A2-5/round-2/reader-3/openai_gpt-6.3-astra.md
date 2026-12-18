1. This is a set of 20 patches for the QEMU 9.0.2 device emulator used by Qubes OS R4.3 HVMs. The README explains which bugs they fix, how to apply them, and which tests passed. No escape from the affected qube's own stubdomain was demonstrated.

2. An HVM guest can crash or corrupt its own QEMU stubdomain through devices that Qubes provides by default. Exposure depends on which devices remain active after boot. Some additional bugs affect devices Qubes never creates.

3. The patches fix memory corruption, crashes, leaks and hangs in graphics, disk, USB and other device emulation. Most are backports from upstream QEMU.

4. R4.3 still uses QEMU 9.0.2, while R4.4 uses a newer version. The text explains why the patches stayed in the tracker, but doesn't say why these particular backports were chosen over upgrading QEMU.

5. I'd ask for results from the complete 20-patch series. The documented application check covers 18 patches, and the second test run still shows two IDE failures and two USB aborts. Were those cases rerun after applying `0019` and `0020`? I'd also want a live Xen stubdomain test before recommending deployment.

6. I'd have skimmed these sentences:

   > They also fix the stale BMDMA callback of `piix3-ide` (`0018`), `usb-uas` (`0008`), xHCI and SCSI.

   > Advisory 46 and the record of unsent patches give the reasons.

   > The round-2 final tree is `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`, assembled independently by two reviews; the first published series gave `3c9186156d7a9970d77e9ff5c9f635fe555c1f51` (`cross-signoff-rounds-1-2-3.md`, Target 3B).

   > Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.

7. There is no collapsed “Testing and verification” section. “How they were tested” is already visible. I'd open “Review records” to look for evidence that the final two patches were tested together with the other 18.
