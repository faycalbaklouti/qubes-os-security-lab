1. This updates the proof page for a guest-memory lifetime bug in the Xen VirtIO-GPU server. Upstream fixed the original failure, but three guest commands can still leave a context writing through an invalid pointer. The new results come from a harness, not a live Xen run.

2. A guest kernel that skips the normal context detach can cause the server to crash or overwrite unrelated memory. The documented Xen setup runs the server in dom0. No current Qubes OS user is affected because the server hasn't shipped.

3. The documentation distinguishes the original live results from the remaining failures on main, explains what upstream fixed, and adds logs for the new tests. It also records two unrelated availability problems. It doesn't change the server.

4. The distinction matters because the old prototype no longer applies to main, and the live tests don't establish that the remaining failures occur on the current code. The finding stays in the tracker pending a packaged Xen preview and live confirmation.

5. I'd ask for the adapted harness used on 21 December. Without it, I can't reproduce the new results from this folder. I'd also check whether the 18 December package search still supports the statement that nobody is affected today, and whether the two unrelated findings belong on separate pages.

6. I would have skimmed these sentences:

   > The drop calls `munmap` and `IOCTL_GNTDEV_UNMAP_GRANT_REF`.

   > That was line 119 of `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer].

   > The qube kernel is `6.18.66-2.qubes.fc41`, and both PVH qubes use `fedora-44-xfce`.

   > Nothing in these results depends on timing or memory use, so KSM doesn't affect them.

   > By the source, the fork that main pins, `ec9b7409aa7b`, still has the three cross-domain bugs of the [rutabaga_gfx page](../magma-gpu__rutabaga_gfx__cross-domain-guest-commands/README.md).

7. There's no “Testing and verification” section to open. The visible results table already answers my first question about what still fails. I'd open the harness log to check the controls and the distinction between a crash and a write into reused memory.
