1. This updates the status of three reported problems: USB keyboard acceptance during Qubes setup, template signature checks in the ISO builder, and encrypted Wyng backups. It distinguishes fixes merged upstream from fixes users can get in a release.

2. Readers of the README get stale information about which fixes are still under review. The Wyng status page also sends them to the wrong issue tracker and doesn't identify the fix for each branch correctly.

3. It marks the USB keyboard issue completed, notes that the merged fix has no R4.3 package yet, and links the builder PR that replaced ours. It records the Wyng fixes by branch, corrects the Codeberg link and explains that the latest release still lacks the fix.

4. Keeping the release status alongside the merge status lets readers tell whether an upstream fix is available to them. The branch-specific commits let them check which Wyng versions contain it.

5. I'd check the upstream merge and closure dates, R4.3 package availability, and the Wyng tags and branch commits. I'd also check whether the builder proof covers the merged #275 or only our superseded #273, and whether the README's Wyng link points to Codeberg too.

6. I skimmed these sentences in the unchanged portions of the affected rows:
   - “The advisory also covers the `Contents` repository of Qubes-Community, `securedrop-client` (`Proxy`, `Export`, `Log`), `securedrop-workstation` and `maqp/tfc`.”
   - “Also `nftables` captures in 4 network namespaces, and 100% of the upstream `securedrop-workstation` (`257`) and `securedrop-client` (`21+110+6+30`) suites.”
   - “Dual review, round 3: 8/8 PASS.”
   - “Also a harness that runs the real `install.sh` with real `git` and `gpg`.”

7. No “Testing and verification” section is visible. For this documentation change, I'd follow the upstream links and check the release records directly.
