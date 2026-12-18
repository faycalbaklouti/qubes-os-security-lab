1. This is an index of seven patch series from the Qubes OS security audit. It shows what each series covers, where to find the evidence, which fixes reached upstream and how to avoid applying overlapping patches.

2. A compromised HVM qube can crash Xen, affecting the whole host. The page says Xen fixed this upstream, but no Qubes package carried the fix when checked on 16 December. Most other entries name the affected components without explaining the user impact.

3. The page documents the patch sets, their upstream status and the exceptions to the usual patch application instructions. It identifies fixes that upstream has already shipped and patches that must be applied together or only once.

4. Some patches supersede older ones, some depend on others, and some appear under multiple filenames. The stacking instructions help maintainers choose the right patches for their branch.

5. I'd check whether a Qubes package now carries XSA-549. I'd also ask what someone running `qubes-gui-daemon` 4.3.21 should apply, since the stacking instructions stop at 4.3.20 and only the first of the two fixes has merged.

6. I would have skimmed these sentences:
   - “Models from two families reviewed every series below, including the non-overlapping second-pass commits.”
   - “Full reviews from both model families and notes on blocked provider runs: `verification/verified-patches/post-saturation/`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no “Testing and verification” section to open. I'd follow Trace 40 for the Xen crash and the relevant folder's verification record before applying a series.
