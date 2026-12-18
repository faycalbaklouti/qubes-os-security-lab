1. This is an index of seven patch series from the December 2026 Qubes OS audit. It links each series to its advisories and evidence, records which fixes reached upstream, and explains how to apply overlapping patches without duplicating them.

2. A compromised HVM qube can crash Xen, affecting the whole machine. The text says Xen fixed this upstream, but no Qubes package included the fix when checked on 16 December. It doesn't explain the user impact of most other patches.

3. The README documents the patch sets, their upstream status, and which patches to apply together or only once. It distinguishes fixes available upstream from those available in Qubes packages.

4. Some patches are identical across folders, others supersede earlier fixes, and the GUI patches depend on the installed version. Applying every file in order would be wrong.

5. I'd check whether the Xen packaging status changed between 16 and 18 December. I'd also ask whether users running `qubes-gui-daemon` 4.3.21 still need commit 2/2 and, if so, which patch to apply. The stacking instructions stop at 4.3.20.

6. I skimmed these sentences:

   > Models from two families reviewed each post-saturation patch series: Xen `4.19.6-7`, Linux `6.18.65`, the QEMU `9.0.2` stubdomains, `qubes-gui-daemon`, the userspace IPC, unpacker, U2F and proxy tools, `qubesd` with Linux networking and Whonix, and the second-pass commits that don't overlap with them.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There's no “Testing and verification” section to open. I'd follow the Xen trace and the GUI proof links to check the two fixes highlighted in the introduction.
