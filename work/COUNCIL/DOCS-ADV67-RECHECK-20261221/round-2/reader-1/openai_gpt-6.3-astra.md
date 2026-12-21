1. This updates the Windows PV disk driver advisory to cover both Qubes Windows Tools releases available for Qubes OS 4.3. Both drivers report the same version number, but only the newer one has been shown to leak memory in a live test.

2. A compromised storage qube can read unrelated memory from a Windows qube that uses its block device through the Xen PV storage driver. This affects an uncommon, opt-in configuration.

3. The advisory distinguishes the tested release from the older release with the same flaw in its source. It adds file hashes to identify the installed driver, explains where the older code differs and updates the fix and reporting status as of 21 December 2026. It doesn't change the driver.

4. The version number alone can't distinguish the two drivers. The hashes let users identify their build, and the separate source analysis explains why the workaround applies to both without claiming that both leaked in testing.

5. I'd check the hashes against the shipped binaries and ask what establishes the exact source commit for each build. The package pinning dates and matching log messages support the attribution, but do they establish it conclusively?

6. I'd have skimmed these sentences:

   > andrewdavidwong labelled the Qubes issue on 17 December.

   > The PV driver package has pinned `db1af4dede92` since August 2026: in its version 4.2.1 ([`b3a10ee`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/tree/b3a10ee8e6597fa43a1ed826b449a9e92c675e68)), on its R4.3 branch and on its development branch for R4.4.

   > From March 2025 to April 2026 it pinned `054c2e534d01`, also used at the R4.3.0 tag ([`388c821c173f`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/tree/388c821c173f294812302318cd55da9c07ca63b7)).

   > Qubes Windows Tools 4.3.0-1 is from December 2026, and 4.2.2-1 from November 2025.

   > Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

   > Update of 21 December 2026: source and package checks and text by Claude Opus 5.5, review by GPT 6.3 Astra.

7. There's no “Testing and verification” fold in the supplied text. I'd open the proof folder to check the package identification and the unmodified rebuild, since those underpin the expanded scope of the advisory.
