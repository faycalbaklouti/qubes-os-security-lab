1. This brings the Qubes OS 4.3.2 security audit up to date as of 18 December 2026. It covers two more official security bulletins, newly published findings, upstream responses and new evidence from AMD hardware.

2. Qubes users following the old instructions could miss the fix for a qube hiding its window title and most of its colored frame. The tracker also tells readers that some fixes are still pending or unavailable when they have already merged or reached a package repository.

3. It adds QSB-131 and QSB-132, updates the package versions and restart instructions, and revises the advisory indexes and upstream status across the documentation. It records the AMD test results and distinguishes fixes available through normal updates from those still in testing.

4. The same findings appear in several places, so readers need consistent advice whether they start with the README, an advisory or a workaround. The text explicitly explains that some filenames retain their earlier severity to preserve existing links.

5. I'd check the package versions and restart instructions against the bulletins, particularly whether users with a separate GUI domain need to update it for QSB-132. I'd also check that the HVM networking proof clearly identifies which proposed fix it tested, since the implementation has moved to different repositories. The community index should make clear that the RemoteVM gRPC finding requires a non-default configuration and that the SSH test stopped at the transport.

6. I would have skimmed these sentences:

   - “Two reports joined the [advisory index][advisories], and advisory 77 gained results from an AMD host.”
   - “That day the audit reported 13 findings.”
   - “Five went to community projects as issues, and one went to GitHub as that comment.”
   - “Five went to the Xen and SecureDrop security teams, one to the SeaBIOS list, and one as an RFC patch series to the igb maintainers.”
   - “Nine more reports reached folder `02` that day too, 83 to 90 with two numbered 87, and folder `04` gained six, 05 to 10.”
   - “Three of the pages are about qubes-mcp, version 1.2.0.”
   - “On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0.”
   - “A second AI model judged each finding from the recorded output alone ([live runs][p-live43]).”

7. There is no visible “Testing and verification” section to open. I would open the linked GUI and AMD test records because they support changes to the advice users are given.
