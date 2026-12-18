1. This updates the audit documentation for 18 December 2026. It adds a temporary workaround for blocked Arch Linux template updates, corrects the status of the input diversion audit, and connects test records to their upstream pull requests.

2. Users of the community Arch Linux template can't install updates because the new Xorg server exceeds the ABI versions accepted by `qubes-vm-gui`. The audit also found that new qube windows can bypass Xfce's optional focus stealing prevention and that the device attachment prompt interprets device names as markup. The previous coverage page overstated how much of the audit had been independently checked.

3. It documents how to identify the Arch dependency conflict, temporarily hold three packages, verify the workaround and undo it. It distinguishes the tested build from the fix still needed in the R4.3 repository. It also corrects the audit coverage, records the Whonix shutdown regression test results and replaces internal identifiers in the proof index with repository names and issue or PR numbers.

4. Holding just the two Xorg server packages leaves a conflict with the input driver. Holding all three allowed other updates to proceed and kept the GUI working in the test. The workaround is temporary because the held packages receive no fixes. The audit limits its conclusions to the two areas that received independent review.

5. I'd check that the linked test record supports the three-package workaround and the claimed GUI results. Does the workaround also work on a never-updated template? The instructions describe its error messages, but the test explicitly excludes it. I'd also check the new links and whether the proof index entry “Item 06 (c)” could name the actual behavior being tested.

6. I would have skimmed these sentences:

   - “This page holds the measurements, the change and its tests.” (Repeated across three proof pages.)
   - “The test ran from the RPM built from the branch, with the runner of the repository.”
   - “The maintainer asked on that PR for a test in the repository.”
   - “The audit confirmed two `bug:low` findings and no security issue there.” (On its second appearance.)
   - “The boot tests in section 15 and the lines about them by Claude Opus 5.5, reviewed by GPT 6.3 Astra.”

7. There is no “Testing and verification” fold in the supplied text. I would open the linked Arch test record because the workaround changes which packages receive updates, and I'd want to see the results before recommending it.
