# Council DOCS-REFRESH-20261218-0912, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 94 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261218-0912/round-1/cut-docs.patch` (30 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes has fixed four of them in security bulletins (ranks 3, 4, 9 and 10)." WITH "Qubes security bulletins fixed ranks 3, 4, 9 and 10."
- REPLACE "the race on the vCPU time area that patch `11327-02` of this repository fixes" WITH "the vCPU time area race fixed by patch `11327-02`"
- REPLACE "XSA-552 credits an automated scan run by AMD, and this audit's own claim about the race stays retracted" WITH "XSA-552 credits AMD's automated scan. This audit's claim remains retracted"
- REPLACE "Updates reach `security-testing` first, as the bulletins explain." WITH "Updates reach `security-testing` first."
- REPLACE "The full list, with 15 more submissions and everything held back or retracted, is on the [coverage page][uncovered]." WITH "The [coverage page][uncovered] lists 15 more submissions and everything held back or retracted."
- REPLACE "It makes dom0 verify update packages with the keys of the enabled repositories only." WITH "Dom0 now verifies updates using only enabled repositories' keys."
- REPLACE "marmarek closed the issue on 16 December, and he considers a backport to R4.3 after more testing in `main`." WITH "marmarek closed the issue on 16 December and is considering an R4.3 backport after more testing in `main`."
- REPLACE "the race on the vCPU time area that the `11327-02` patch of this repository fixes" WITH "the vCPU time area race fixed by patch `11327-02`"
- REPLACE "It was filed on 12 December as an issue with the patch linked." WITH "Filed on 12 December with a link to the patch."
- REPLACE "The fix followed on 17 December as the pull request" WITH "The fix followed on 17 December as PR"
- REPLACE "Neither the issue nor the pull request had a reply from a maintainer on 18 December 2026." WITH "Neither had a maintainer reply as of 18 December 2026."
- REPLACE "The bug report went to the Xen security team on 17 December 2026, and there is no reply yet." WITH "Reported to the Xen security team on 17 December 2026. No reply yet."
- REPLACE "and there is no reply yet." WITH "with no reply yet."
- REPLACE "A priority review lowered the rating from medium before the report was filed:" WITH "Reviewers lowered the rating from medium before filing:"
- REPLACE "The fix states were checked on 18 December 2026." WITH "Fix status checked 18 December 2026."
- REPLACE "Each of the 66 older reports links to its check using standalone C and Python harnesses and ELF disassembly." WITH "All 66 older reports link to checks using standalone C and Python harnesses and ELF disassembly."
- REPLACE "On 18 December 2026 the dom0 `current` repository, which a normal update of dom0 uses, had" WITH "On 18 December 2026 the default dom0 repository, `current`, had"
- REPLACE "There is no safe way to test the memory bug on your own vault. Use the version instead:" WITH "You can't safely test the memory bug on your own vault. Check the version instead:"
- REPLACE "refuses the option in the backend and in the client, and nobody has reviewed it yet." WITH "refuses the option in both the backend and client. No review yet."
- REPLACE "The package is in the R4.4 development testing repository, and there is no R4.3 package yet." WITH "The package is in R4.4 development testing. No R4.3 package yet."
- REPLACE "Only a thin band in the color of the qube stays visible at the top." WITH "Only a thin band of the qube's color remains at the top."
- REPLACE "The block prints the default of dom0, which is the interface qube of every qube unless you use another one." WITH "The block prints dom0's default. Dom0 is the default interface qube."
- DELETE "Version 4.3.20 doesn't have the fix."
- REPLACE "Then put back, in dom0, the values that the check printed before you changed them." WITH "Then restore the original values in dom0 using the check's output."
- REPLACE "A fixed test plan ran on bare-metal Qubes OS 4.3.2 and on the R4.4 development build in a virtual machine." WITH "The same test plan ran on bare-metal Qubes OS 4.3.2 and a virtualized R4.4 development build."
- REPLACE "The audit of qubes-mcp 1.2.0 found three security problems, all rated low, and three bugs that are not security issues." WITH "The qubes-mcp 1.2.0 audit found three low-rated security issues and three non-security bugs."
- DELETE "fwupd's issue forms exclude reports filed by AI agents, so this audit filed no issue there. It sent the fix for the fwupd finding as the pull request [fwupd/fwupd#11617][pr11617] on 17 December 2026."
- REPLACE "The security rules of the Xen Project count both as security issues." WITH "Xen classifies both as security issues."
- REPLACE "Both Xen reports went to the Xen security team without patches on 17 December 2026." WITH "Both reports went to Xen's security team without patches on 17 December 2026."
- REPLACE "Its cost on AMD, where the Qubes default would change, was unmeasured when this review was written." WITH "At review time, its cost was unknown on AMD, where the Qubes default would change."

### Reader

1. This brings the Qubes OS 4.3.2 security audit up to date as of 18 December 2026. It covers two more official security bulletins, newly published findings, upstream responses and new evidence from AMD hardware.

2. Qubes users following the old instructions could miss the fix for a qube hiding its window title and most of its colored frame. The tracker also tells readers that some fixes are still pending or unavailable when they have already merged or reached a package repository.

3. It adds QSB-131 and QSB-132, updates the package versions and restart instructions, and revises the advisory indexes and upstream status across the documentation. It records the AMD test results and distinguishes fixes available through normal updates from those still in testing.

4. The same findings appear in several places, so readers need consistent advice whether they start with the README, an advisory or a workaround. The text explicitly explains that some filenames retain their earlier severity to preserve existing links.

5. I'd check the package versions and restart instructions against the bulletins, particularly whether users with a separate GUI domain need to update it for QSB-132. I'd also check that the HVM networking proof clearly identifies which proposed fix it tested, since the implementation has moved to different repositories. The community index should make clear that the RemoteVM gRPC finding requires a non-default configuration and that the SSH test stopped at the transport.

6. I would have skimmed these sentences:

   - “Two reports joined the [advisory index][advisories], and advisory 77 gained results from an AMD host.”
   - “That day the audit reported 13 findings.”
   - “Five went to community projects as issues, and one went to GitHub as that comment.”
   - “Five went to the Xen and SecureDrop security teams, one to the SeaBIOS list, and one as an RFC patch series to the igb maintainers.”
   - “Nine more reports reached folder `02` that day too, 83 to 90 with two numbered 87, and folder `04` gained six, 05 to 10.”
   - “Three of the pages are about qubes-mcp, version 1.2.0.”
   - “On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0.”
   - “A second AI model judged each finding from the recorded output alone ([live runs][p-live43]).”

7. There is no visible “Testing and verification” section to open. I would open the linked GUI and AMD test records because they support changes to the advice users are given.
