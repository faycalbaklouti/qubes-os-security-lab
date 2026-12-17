1. This documents a review of 377 entry points into trusted Qubes OS components. It reports two low-severity security findings, several functional bugs and the claims that didn't survive verification. A separate advisory explains the GUI domain finding and a workaround.

2. On Qubes OS 4.3.2, a compromised GUI domain configured with limited rights can still assign dom0's PCI devices to itself and the qubes it displays, and change their settings. The default configuration already grants those rights by design. On the 4.4 development build, any qube can learn when unrelated qubes shut down and see their domain IDs.

3. The change adds the audit report and advisory 92. The advisory explains how to check the configuration and restrict local permissions, at the cost of losing some management functions. It doesn't change Qubes OS itself.

4. The local permissions are independent of the global setting, so restricting global access alone doesn't solve the problem. The workaround demonstrates that read-only local permissions prevent the assignment, but maintainers still need to decide which operations a limited GUI domain should retain.

5. I'd check four things before merging:
   - Does the workaround work as written in a real GUI session, and which ordinary operations stop working?
   - Should the affected-configuration check distinguish `ro` from an omitted key, given that the intended local rights for `ro` are unsettled?
   - Why does the results table describe both panel menus as demonstrated live when the detailed account says the group menu was untested?
   - Are the two qrexec services found during verification included in the 377 entry points? Has the independent review of the 4.4 finding finished?

6. I would have skimmed these sentences because they repeat earlier information or describe the review process rather than its results:

   > The setup is opt-in.

   > The boundary is dom0's hardware and the device configuration, which the maintainer said the limited setup should not change.

   > Which local rights a limited GUI domain keeps is for the maintainers to decide.

   > The maintainers must decide which local rights the formula should remove in limited mode.

   > Each initial review was followed by an attempt to refute every claim.

   > The verification pass then checked the claims, reran the live tests where it could and searched the tracker and GitHub for duplicates.

   > These entry points had no earlier line-by-line review.

7. There is no “Testing and verification” section to open. I'd follow the advisory's proof link and open the decisive lines for the 4.4 finding. Those are the two security claims I'd want to check against the recorded results before merging.
