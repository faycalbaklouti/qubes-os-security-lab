1. The Xen build of the VirtIO-GPU server can write replies through a guest memory mapping that no longer exists. Upstream fixed the original failure, but three guest commands can still leave the server with a stale pointer.

2. A guest kernel that skips detaching a resource from its context can cause the server to crash or overwrite unrelated memory. Ordinary Linux guests detach first. No Qubes OS users are affected today because the server isn't shipped yet.

3. The update distinguishes the original bug, demonstrated with real Xen grants on 14 December, from the remaining cases demonstrated in a harness on 21 December. It documents the upstream fix, adds logs and records two other availability bugs. It doesn't change the server.

4. The original proof no longer describes current main. Keeping the two sets of results separate makes clear what upstream fixed and what still needs confirmation on Xen.

5. Where is the adapted harness for the 21 December runs? Without it, I can't reproduce the main result from the published files. I'd also check whether the package status is still current and whether the two unrelated availability findings belong on separate pages.

6. I would have skimmed these sentences:

   - “The drop calls `munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`.”
   - “That was line 119 of `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer].”
   - “That holds for the audited `890f0694` and, by a search of its source, for its newer head `2df70bc8` on 18 December.”
   - “An XXX comment in the code marks the assumption.”
   - “Its 256 entries took 4 KiB of the command.”
   - “By the source, the fork that main pins, `ec9b7409aa7b`, still has the three cross-domain bugs of the [rutabaga_gfx page](../magma-gpu__rutabaga_gfx__cross-domain-guest-commands/README.md).”

7. There's no “Testing and verification” fold here. I'd read the visible results table and open the harness log to check the controls and the distinction between simulated and real Xen grants.
