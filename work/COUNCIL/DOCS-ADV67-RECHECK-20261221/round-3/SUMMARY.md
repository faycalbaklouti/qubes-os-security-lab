# Council DOCS-ADV67-RECHECK-20261221, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 36 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV67-RECHECK-20261221/round-3/cut-docs.patch` (9 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The QWT-NG test qube had a Xen PV storage adapter too, but this audit didn't check which driver it uses."
- REPLACE "The control run showed none of these bytes, and a run with a prototype driver set showed none either." WITH "Neither the control run nor the run with a prototype driver set showed these bytes."
- REPLACE "The newest release in R4.3 `current` is Qubes Windows Tools 4.2.2-1. Its driver comes from older source with the same flaw, but this audit didn't test it." WITH "Qubes Windows Tools 4.2.2-1, the newest release in R4.3 `current`, has an untested driver built from older source with the same flaw."
- REPLACE "Upstream `xenvbd` has the same code, and there is no fix yet. Until there is one," WITH "Upstream `xenvbd` has the same code. Until a fix is available,"
- REPLACE "A reference change in three parts stopped the leak in a test build and passed the normal-use checks." WITH "A three-part reference change stopped the leak in a test build and passed the normal-use checks."
- REPLACE "An earlier prototype also stopped the leak but isn't proposed, because its storage driver also stops retrying requests when it runs short of resources." WITH "An earlier prototype stopped the leak but isn't proposed because its driver stops retrying requests when resources run short."
- REPLACE "The driver in 4.2.2-1 has the same version number but is built from older source with the same flaw." WITH "The 4.2.2-1 driver reports the same version but uses older source with the same flaw."
- REPLACE "To tell them apart, compare the output of this PowerShell command with the hashes below:" WITH "Compare this PowerShell command's output with the hashes below:"
- REPLACE "The steps below refer to `xenvbd` at" WITH "These steps describe `xenvbd` at"

### Reader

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
