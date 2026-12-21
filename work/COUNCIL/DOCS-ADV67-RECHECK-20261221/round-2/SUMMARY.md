# Council DOCS-ADV67-RECHECK-20261221, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 44 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV67-RECHECK-20261221/round-2/cut-docs.patch` (13 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The QWT-NG test qube had a Xen PV storage adapter too, but this audit didn't check which driver it uses."
- REPLACE "The control run showed none of these bytes, and a run with a prototype driver set showed none either." WITH "Neither the control run nor the run with a prototype driver set showed any of these bytes."
- DELETE "The newest release in R4.3 `current` is Qubes Windows Tools 4.2.2-1. Its driver comes from older source with the same flaw, but this audit didn't test it."
- REPLACE "Upstream `xenvbd` has the same code, and there is no fix yet. Until there is one, don't attach block devices from less trusted qubes to a Windows qube that uses this driver." WITH "Upstream `xenvbd` has the same code. Until a fix is available, don't attach block devices from less trusted qubes to a Windows qube that uses this driver."
- REPLACE "The driver in 4.2.2-1 has the same version number but is built from older source with the same flaw." WITH "The 4.2.2-1 driver has the same version number and flaw but uses older source."
- REPLACE "The hashes under [Affected shipped packages](#affected-shipped-packages) tell the two files apart." WITH "Compare the [package hashes](#affected-shipped-packages) to tell them apart."
- REPLACE "The Qubes PV driver package pins the `xenvbd` commit for Qubes Windows Tools. These are the two newest releases in R4.3:" WITH "The Qubes PV driver package pins these `xenvbd` commits for the two newest Qubes Windows Tools releases in R4.3:"
- REPLACE "4.3.0-1, in `current-testing`: leaked in the test, with the file from the package and with an [unmodified rebuild](../../proofs/xenproject__xenvbd__live-sector-size-memory-leak/logs/03-unmodified-rebuild.log) of this commit." WITH "4.3.0-1 (`current-testing`): both the packaged driver and an [unmodified rebuild](../../proofs/xenproject__xenvbd__live-sector-size-memory-leak/logs/03-unmodified-rebuild.log) leaked."
- REPLACE "From March 2025 to April 2026 it pinned `054c2e534d01`, which is also the pin at its tag for the R4.3.0 release" WITH "From March 2025 to April 2026 it pinned `054c2e534d01`, also used at the R4.3.0 tag"
- REPLACE "The driver file in 4.2.2-1 also contains log messages that are in `054c2e534d01` but not in `db1af4dede92`." WITH "The 4.2.2-1 driver contains log messages found in `054c2e534d01` but not `db1af4dede92`."
- REPLACE "Both packages install different `xenvbd.sys` files with version <version>. To identify the installed driver, compare the output of this PowerShell command with the hashes below:" WITH "Both `xenvbd.sys` files report version <version>. To tell them apart, compare this PowerShell output with the hashes below:"
- REPLACE "but it doesn't check the new value at all, apart from logging an error for zero." WITH "but its only check logs an error for zero."
- REPLACE "That release wasn't tested, so whether it leaks memory the same way is unknown." WITH "That release wasn't tested, so the same leak remains unconfirmed."

### Reader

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
