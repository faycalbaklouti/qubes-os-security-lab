1. The advisory explains how a compromised storage qube can read unrelated memory from a Windows qube. The update distinguishes the Qubes Windows Tools release that demonstrated the leak from an older release whose source has the same flaw but hasn't been tested.

2. Windows qubes using `xenvbd.sys` with a disk attached from a compromised qube can expose memory from other Windows processes. This requires an opt-in configuration. The leak was demonstrated with Qubes Windows Tools 4.3.0-1 in R4.3 `current-testing`.

3. The update identifies the affected package versions and their source commits, adds file hashes to distinguish drivers with identical version numbers, and explains how the older implementation differs. It also dates the upstream fix and reporting status. It doesn't change the driver.

4. Both packages report driver version <version>, so the version alone cannot tell users which binary they have. The distinction also matters because the older release in `current` has source evidence, not a demonstrated leak.

5. I'd check the evidence connecting each shipped binary to its stated source commit, particularly the older one. Does the build record establish the exact commit, or do the distinctive log messages establish only which implementation it contains? I'd also check the package hashes and repository assignments against the published artifacts.

6. I would have skimmed these sentences:

   - “The PV driver package has pinned `db1af4dede92` since August 2026.”
   - “Its version 4.2.1 has that pin ([`b3a10ee`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/tree/b3a10ee8e6597fa43a1ed826b449a9e92c675e68)), and so do its R4.3 branch and its development branch for R4.4.”
   - “Before April 2026 the package pinned `054c2e534d01`.”
   - “That is also the pin at its tag for the R4.3.0 release ([`388c821c173f`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/tree/388c821c173f294812302318cd55da9c07ca63b7)).”
   - “andrewdavidwong labelled the Qubes issue on 17 December.”

7. There's no “Testing and verification” fold in the supplied text. I'd open the linked proof folder to check the package provenance and unmodified rebuild, since those are central to the updated claims.
