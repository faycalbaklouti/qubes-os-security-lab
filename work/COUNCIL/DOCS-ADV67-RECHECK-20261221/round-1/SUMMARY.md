# Council DOCS-ADV67-RECHECK-20261221, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 38 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV67-RECHECK-20261221/round-1/cut-docs.patch` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes Windows Tools installs that driver, which comes from the upstream Xen PV drivers." WITH "Qubes Windows Tools installs this upstream Xen PV driver."
- REPLACE "The QWT-NG test qube had a Xen PV storage adapter too, but this audit didn't check which driver it uses." WITH "The QWT-NG test qube had a Xen PV storage adapter, but its driver wasn't checked."
- REPLACE "The control run showed none of these bytes, and a run with a prototype driver set showed none either." WITH "Neither the control run nor the run with a prototype driver set showed these bytes."
- REPLACE "The newest release in R4.3 `current` is Qubes Windows Tools 4.2.2-1. Its driver comes from older source with the same flaw, but this audit didn't test it." WITH "Qubes Windows Tools 4.2.2-1, the newest release in R4.3 `current`, has an untested driver built from older source with the same flaw."
- REPLACE "A reference change in three parts stopped the leak in a test build and passed the normal-use checks." WITH "A three-part reference change stopped the leak in a test build and passed the normal-use checks."
- REPLACE "An earlier prototype also stopped the leak but isn't proposed, because its storage driver also stops retrying requests when it runs short of resources." WITH "An earlier prototype stopped the leak but isn't proposed because its storage driver stops retrying requests when resources run short."
- REPLACE "Version <version> is the version that leaked in the test, from Qubes Windows Tools 4.3.0-1." WITH "Version <version> from Qubes Windows Tools 4.3.0-1 leaked in the test."
- REPLACE "The driver in 4.2.2-1 has the same version number, but it is a different build from older source with the same flaw." WITH "The driver in 4.2.2-1 has the same version number but is built from older source with the same flaw."
- REPLACE "The Qubes PV driver package decides which `xenvbd` commit goes into Qubes Windows Tools." WITH "The Qubes PV driver package pins the `xenvbd` commit for Qubes Windows Tools."
- REPLACE "The `xenvbd.sys` in 4.2.2-1 also contains log messages that exist only in the older source." WITH "The `xenvbd.sys` in 4.2.2-1 contains log messages unique to the older source."
- REPLACE "Both packages install a `xenvbd.sys` with file version <version>, but the files differ." WITH "Both packages install different `xenvbd.sys` files with version <version>."
- DELETE "The test used the one from 4.3.0-1."
- REPLACE "To see which one a Windows qube has, compare the output of this PowerShell command with the hashes below:" WITH "To identify the installed driver, compare this PowerShell output with the hashes below:"
- REPLACE "which was still the newest upstream commit on 21 December 2026." WITH "the latest upstream commit as of 21 December 2026."
- REPLACE "This audit didn't test that release, so whether it leaks memory the same way is unknown." WITH "That release wasn't tested, so whether it leaks memory the same way is unknown."

### Reader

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
