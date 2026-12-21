1. This updates the advisory about a compromised storage qube reading unrelated memory from a Windows qube. It distinguishes the two shipped Windows driver builds, which report the same version, and explains which one actually leaked in testing.

2. Windows qubes using the Xen PV storage driver with a disk attached from a compromised qube can expose memory from other Windows processes to that qube. The leak was demonstrated with Qubes Windows Tools 4.3.0-1. The older 4.2.2-1 release has the same underlying flaw, but whether it leaks the same way is unknown.

3. The advisory identifies the affected packages and their source revisions, provides hashes to distinguish the installed drivers, and explains how the older implementation differs. It updates the upstream status and retains the workaround. It doesn't fix the driver.

4. Both binaries report version <version>, so the version number alone can't tell users which build they have. Separating source inspection from live testing also avoids claiming that the older release demonstrated the same leak.

5. I'd check what establishes the exact source revision of each shipped binary. The package pin history and distinctive log messages support the attribution, but are they enough to establish the exact commits? I'd also verify both hashes against the distributed packages.

6. I would have skimmed these sentences:

   > andrewdavidwong labelled the Qubes issue on 17 December.

   > The PV driver package has pinned `db1af4dede92` since August 2026: in its version 4.2.1 ([`b3a10ee`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/tree/b3a10ee8e6597fa43a1ed826b449a9e92c675e68)), on its R4.3 branch and on its development branch for R4.4.

   > From March 2025 to April 2026 it pinned `054c2e534d01`, also used at the R4.3.0 tag ([`388c821c173f`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/tree/388c821c173f294812302318cd55da9c07ca63b7)).

   > Qubes Windows Tools 4.3.0-1 is from December 2026, and 4.2.2-1 from November 2025.

   > Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

7. There is no “Testing and verification” fold in the supplied text. I'd open the linked proof folder and unmodified rebuild log to check the distinction between the shipped binary and the rebuilt driver.
