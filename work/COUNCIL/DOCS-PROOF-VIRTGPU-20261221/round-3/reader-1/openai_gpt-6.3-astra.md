1. The Xen VirtIO-GPU server can write replies through a guest memory mapping that no longer exists. Upstream fixed the original failure, but the revised proof documents three cases that remain on main.

2. A guest kernel that skips the normal context detach can cause the server to crash or overwrite unrelated memory. No Qubes OS users are affected today because the server isn't shipped yet. The ordinary Linux guest driver also avoids this path.

3. The documentation separates the original live Xen results from the newer harness results, explains what upstream fixed and records the remaining failures. It also documents two unrelated availability defects. It doesn't change the server.

4. The upstream fix keeps mappings alive for the resource's lifetime, but a context can retain pointers beyond that lifetime. The prototype accounts for that distinction. The finding stays in the tracker because the server isn't packaged and the remaining cases haven't been confirmed on live Xen.

5. Where is the adapted harness used for the 21 December results? The page explicitly says it isn't included, so readers can't reproduce the central new evidence from this folder. I'd also check whether the package status has changed since 18 December and whether the two availability defects belong on separate proof pages.

6. I would have skimmed these sentences:

   > That was line 119 of `sglist_to_rutabaga_iovecs()` in [`renderer.rs`][renderer].

   > The bare-metal and nested runs give the same results.

   > Nothing in these results depends on timing or memory use, so KSM doesn't affect them.

   > The audit notes cover the other findings.

7. There is no “Testing and verification” fold in this text. The results are already visible, and I'd read the 21 December table and trace. I wouldn't open the older reproduction steps unless I needed to verify the original finding.
