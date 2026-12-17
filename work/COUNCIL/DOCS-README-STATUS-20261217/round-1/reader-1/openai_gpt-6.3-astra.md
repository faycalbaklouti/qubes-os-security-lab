1. The README and upstream status page are catching up with fixes for USB keyboard handling, Wyng backups and Qubes ISO builds. Two fixes have merged upstream, and Wyng has patched both development branches without publishing a release.

2. Readers checking whether they're still affected get outdated information about which fixes are open, merged or available to install. The Wyng status page also points to the wrong issue tracker and omits the `09alpha` fix commit.

3. It records the USB keyboard fix's merge and pending R4.3 package, identifies the ISO builder PR that superseded ours, and updates Wyng's branch fixes, release status and Codeberg link.

4. Keeping the status beside each finding lets readers distinguish an upstream fix from one they can install.

5. I'd check the merge dates, package availability and Wyng release tags against upstream. Does the README's existing Wyng issue reference also point to Codeberg? Does the ISO builder proof cover the merged replacement PR or only our original patch?

6. I would have skipped these unchanged sentences in the Wyng row:
   - “The advisory also covers the `Contents` repository of Qubes-Community, `securedrop-client` (`Proxy`, `Export`, `Log`), `securedrop-workstation` and `maqp/tfc`.”
   - “Also `nftables` captures in 4 network namespaces, and 100% of the upstream `securedrop-workstation` (`257`) and `securedrop-client` (`21+110+6+30`) suites.”
   - “Dual review, round 3: 8/8 PASS.”

7. No. There's no “Testing and verification” section in the supplied text. For this documentation update, I'd follow the upstream links to verify the status claims.
