# Council DOCS-ADV-01-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 77 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 70 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV-01-A2/round-3/cut-docs.patch` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This folder lists the active reports, most important first." WITH "This folder lists the active reports."
- REPLACE "For a plain-English start, read the [ranked overview][overview] or the [tested workarounds][workarounds]." WITH "Start with the [ranked overview][overview] or the [tested workarounds][workarounds]."
- REPLACE "Two comments in the block below promise more than its commands do." WITH "Two comments below overstate what the commands do."
- REPLACE "The next two tables compare stock `v4.3.20` with that version plus the minimal patch `01`, the first version of the pull request." WITH "The next two tables compare stock `v4.3.20` with and without the minimal patch `01`, the first version of the pull request."
- REPLACE "This is the case that the live test showed." WITH "The live test showed this panic."
- REPLACE "The check below also shows whether the workaround is configured. It is read-only." WITH "The read-only check below also shows whether the workaround is configured."
- REPLACE "The colored frame and the `[qube-name]` text in the title bar are how dom0 tells you which qube a window belongs to." WITH "Dom0 identifies the window's qube by its colored frame and the `[qube-name]` text in the title bar."
- REPLACE "In the screenshots of this test, the title bar is the only place on screen where the qube's name is shown." WITH "In the test screenshots, only the title bar shows the qube's name."
- DELETE "With this bug a compromised qube can cover the name on one of its own windows, together with three of the four sides of the colored frame."
- REPLACE "The audit was expanded on 9 December 2026. The expansion added the live captures on Qubes OS 4.3.2 for #13749 and #3354" WITH "On 9 December 2026 the audit added live captures on Qubes OS 4.3.2 for #13749 and #3354"
- DELETE "The page records one template difference as well."
- REPLACE "The other guide assessments come from the Linux network-namespace model or from source reading, and each section states the exact scope." WITH "Each section states the exact scope of its tests or source review."
- REPLACE "The test used a dummy tunnel, not a real VPN and not the kill switch of a user guide." WITH "The test used neither a real VPN nor a guide's kill switch."
- REPLACE "To run the proof from a clone of this repository:" WITH "Run the proof from a repository clone:"

### Reader

1. This rewrites nine Qubes isolation advisories and three reports on community VPN and network setups, along with both indexes. It explains who is affected, what users can do now, and how far the evidence supports each claim.

2. On affected Qubes installations, a compromised qube or stubdomain can undermine memory isolation, window identification, microphone detachment or firewall restrictions. Some community VPN and DNS configurations also let traffic leave unprotected. The reports distinguish those configurations from default Qubes networking.

3. The change puts the impact, update instructions and workarounds first. It distinguishes official fixes from proposed patches, identifies which versions were tested, and separates live results from assisted tests, models and source analysis. It also records earlier claims that were withdrawn. The change itself is documentation only.

4. Readers need to know whether an update protects them, whether they still need a workaround and what the tests actually established. The distinction matters particularly where an earlier patch was tested but the current revision differs.

5. I would check the package and repository status against the linked bulletins, and confirm that each verification claim refers to the right patch revision. Two workaround blocks need particular attention. The named disposable example promises to copy rules and verify persistence across a reload, but does neither. The window-frame workaround still says the global setting was not tested live, although the preceding paragraph says Trace 52 tested it. Why retain misleading comments in instructions users may copy directly?

6. I would have skipped these sentences, especially on subsequent pages:

   - “No advisory in this repository is an official Qubes Security Bulletin.”
   - “The proof notes come with a JSON verdict.”
   - “The proof index has the matrix of unusual mechanisms `M1` to `M12`.”
   - “Trace 46 is the recorded run.”
   - “The maintainer evidence matrix and the historical ledgers record the full provenance: the fourth pass, the third pass and the second pass.”
   - “The model line at the end of this page names the reviewers.”
   - “Two models reviewed the placement, and both said "promote, MEDIUM".”

7. There is no section titled “Testing and verification” in the supplied text. I would open the individual evidence sections for the workaround discrepancies and the reports where the tested patch differs from the current one. Those are the checks most likely to affect my merge decision.
