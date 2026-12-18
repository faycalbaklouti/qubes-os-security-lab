1. This brings the Qubes OS 4.3.2 security audit up to date as of 18 December 2026. It covers two more official security bulletins, new findings, additional hardware tests and the status of fixes sent upstream.

2. Users following the previous update instructions could think they were protected while still missing the fixes in QSB-131 and QSB-132. The advisory lists also lagged behind the reports, fixes and test results.

3. It updates the required package versions, repository availability, restart instructions and workarounds. It also updates the advisory indexes and individual reports, adds the AMD test results and distinguishes fixes that have shipped from those still under review or in testing.

4. Readers need to know whether a finding affects their setup, whether an official update fixes it and what to do until that update arrives. Keeping the existing advisory filenames preserves links even when a finding's rating changes.

5. I would check three things before merging:
   - Do the package versions, repository availability and restart instructions agree with the official bulletins, including for users with a separate GUI qube?
   - The HVM networking entry describes a fix that refuses a live change, but the replacement PRs take a different approach. Does the linked proof cover those PRs or only the original fix?
   - Does the broad claim that Qubes blocks every cross-domain CPU attack covered by a Xen advisory hold for every supported CPU under the stated conditions? The new AMD measurements cover one Zen 5 machine.

6. I skimmed these sentences:

   > The audit reported 12 more findings to community projects, the Xen and SecureDrop security teams, the SeaBIOS list and the igb maintainers.

   > That evening it filed #11422, #11423 and #11424, and sent the fixes qubes-app-linux-split-gpg#125, fwupd/fwupd#11617 and qubes-zfs#5.

   > Folder `02` gained nine more reports (83 to 90, with two numbered 87) and folder `04` gained six (05 to 10).

   > On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0.

   That last sentence appears in three advisories.

   > Five reports were added on 15 December: 67-LOW, 67-MEDIUM-OPTIN, 69-LOW-OPTIN, 75-LOW and 76-MEDIUM-OPTIN.

   > Sixteen more were added on 16 December: 66-MEDIUM, 77-LOW, 78-LOW, 79-LOW-UPSTREAM, 80-HIGH-UPSTREAM, 81-HIGH-UPSTREAM, 82-LOW-OPTIN-UPSTREAM, 83-MEDIUM, 84-LOW-OPTIN, 85-MEDIUM, 86-LOW, 87-LOW, 87-MEDIUM-OPTIN, 88-LOW-OPTIN, 89-LOW-OPTIN and 90-MEDIUM-OPTIN.

   > At review time, its cost on AMD, where the Qubes default would change, was unmeasured.

7. Yes, but I couldn't find a section titled “Testing and verification” in the supplied text. I'd open it to check how the package availability was verified and whether the new AMD measurements support the performance claim.
