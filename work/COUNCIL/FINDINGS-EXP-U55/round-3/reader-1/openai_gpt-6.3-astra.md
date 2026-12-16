1. **What is this about?** Two Xen MSI-X bugs previously identified by source review have now been demonstrated on the hypervisor shipped with Qubes OS 4.3.2. The advisories document their impact, the evidence and the limits of the prototype fixes.

2. **What goes wrong today, and for whom?** A compromised `sys-net` or `sys-usb` can crash the entire machine, costing users unsaved work in every qube. Separately, after an administrator forcibly detaches and reassigns a PCI device, its former owner can interfere with interrupt delivery to the new owner. Normal Qubes OS tools don't reach the second case.

3. **What does the change do?** It adds two advisories, an audit report and supporting proof pages. It distinguishes results on the shipped hypervisor from tests on source builds and corrects earlier conclusions. It doesn't change Xen or publish the prototype patches.

4. **Why this approach?** The earlier audit hadn't demonstrated either effect in practice. Separate proof pages let readers distinguish confirmed behavior from suspected consequences and understand why the two findings have different implications for Qubes OS and Xen.

5. **What would you check or ask before merging?** I'd check that the linked logs support the results and that the prototype fixes are described consistently. In particular, the race proof says the same runs didn't crash with the fix, but its table shows fixed release builds only. I'd also ask whether the incomplete boot and ping checks were investigated. Without an unmodified baseline, I can't tell whether those failures are regressions. Finally, I'd check whether Xen has confirmed the classifications, since both reports remain unsent.

6. **Which sentences did I skim or would I skip?**

   - “See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes].” (Repeated in both advisories.)
   - “An earlier audit downgraded both bugs after observing no live effect.”
   - “The first pass reviewed Xen 4.19.6.”
   - “The stale-entry runs in the [other proof folder](../../xenproject__xen__msix-stale-entry-after-forced-detach/source-build-runs/README.md) use the same lab scripts.”
   - “The logs use `<lab>` for paths, `<lab-host>` for the lab host and `<builder>` for the build host.”
   - “The test guest got a plain name (`msix-race-xtf`), and its output tags start with `MSIX_RACE_`.”
   - “The logs use `<lab>` for paths and `<lab-host>` for the lab host.”
   - “The test guest got a plain name (`msix-stale-xtf`), and its output tags start with `MSIX_STALE_`.”
   - “Written with AI assistance.” (Repeated on all six pages.)

7. **Would I open "Testing and verification"?** Yes, to check the distinction between shipped and source builds and the incomplete regression results. I didn't see a collapsed section with that title in the supplied text. The proof pages present those results directly.
