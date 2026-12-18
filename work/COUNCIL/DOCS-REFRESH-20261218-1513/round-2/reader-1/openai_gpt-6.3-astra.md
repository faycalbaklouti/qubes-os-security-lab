1. This is the 18 December update to the Qubes OS security lab documentation. It covers blocked Arch Linux template updates, the results of the dom0 input audit, and a regression test for unexpected Whonix shutdowns. It also connects existing test records to their upstream pull requests.

2. Users of the community Arch Linux template can't install updates because the new Xorg server provides ABI versions that `qubes-vm-gui` rejects. Whonix qubes can shut down without warning. In dom0, new qube windows can bypass Xfce's optional focus protection, and the device attachment prompt interprets device names as markup. The audit established no security impact for those two findings.

3. The documentation adds a tested workaround for Arch users, including how to recognize the failure, verify the workaround and undo it. It corrects the audit coverage statement, reports the Whonix regression test results and replaces internal identifiers in the proof index with repository names and upstream references.

4. Holding three packages lets Arch users install other updates while waiting for a rebuilt GUI package. Holding only the two Xorg server packages leaves an input driver conflict. The audit distinguishes independently checked findings from those still awaiting review so readers can tell which conclusions the evidence supports.

5. I'd check three things before merging:
   - Does the workaround apply to a template that has never been updated? The diagnosis covers that case, but the workaround was tested only on a previously updated template.
   - Does the permanent fix section still describe the R4.3 repository accurately, and do the undo instructions cover both dependency error formats?
   - Is the Xfce finding correctly attributed to `qubes-gui-daemon` in the proof index? The coverage page says the window manager review was completed but the GUI daemon review was not.

6. I would have skimmed these sentences because they repeat information already given or describe the document itself:

   > The audit reported [#11425][i11425].

   > The [audit notes](audits/input-diversion-2026-12-18.md) of 18 December cover all four tracks.

   > A second model family checked the window managers and dom0 tools.

   > The audit confirmed two `bug:low` findings and no security issue there.

   > This page holds the measurements, the change and its tests.

   > The maintainer asked on that PR for a test in the repository.

7. No “Testing and verification” section is visible in the supplied text. I'd open the linked Arch test record because the workaround deliberately leaves three packages without fixes, and I'd want to confirm exactly which updates and GUI operations succeeded.
