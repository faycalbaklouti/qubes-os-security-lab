# Council DOCS-REFRESH-20261219-0920, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 38 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261219-0920/round-1/cut-docs.patch` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Its author, valpackett, answered that the patch" WITH "Patch author valpackett replied that it"
- REPLACE "and that it will be dropped from the branch." WITH "and that they'll drop it from the branch."
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "This page lists the audit's confirmed security findings still unfixed upstream, highest priority first, with each project's response."
- REPLACE "the mail of this audit and the code of the projects" WITH "the audit's mail and the projects' code"
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."
- REPLACE "A maintainer answered, but no fix is in progress: they declined, asked for something else first, or acknowledged a private report." WITH "A maintainer declined, asked for something else first, or acknowledged a private report. No fix is in progress."
- REPLACE "Reported, and no maintainer has answered yet. Labels and other triage don't count as an answer." WITH "Reported, but no maintainer has replied. Labels and other triage don't count."
- REPLACE "valpackett, who wrote that code, answered on 19 December:" WITH "Patch author valpackett replied on 19 December:"

### Reader

1. The patch updates the audit tracker after the author of an unreleased Qubes kernel patch replied to issue #11422. They plan to drop the patch, but it was still on the development branch at the last check.

2. On the unreleased qubes-dev kernel, a qube's MMIO requests can reach a dom0 RAM page when a PV dom0 serves the qube a VirtIO device. No released Qubes OS kernel contains the affected code. The tracker still lists the report as unanswered.

3. It adds the author's response to the README, moves #11422 from “No reaction yet” to “Maintainer reaction, no fix,” updates the counts and records the latest GitHub check.

4. The author has answered, but the promised removal hasn't happened yet. The new category reflects both facts. The reason for rewriting the surrounding introductory text and category definitions is not stated.

5. I'd check the author's reply, confirm the patch is still on the branch, and verify that the README's `[i11422]` reference resolves. The counts balance at 104. I'd also ask whether we can keep the original introductory wording, which was shorter and clearer.

6. I would have skimmed these sentences:

   > This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them.

   > It was last checked on 18 December 2026 at 05:57 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects.

   > The fixed findings follow at the end.

   > Reported, and no maintainer has answered yet.

   > Labels and other triage don't count as an answer.

7. No. There's no “Testing and verification” section in the supplied text. For this documentation update, I'd check the linked reply and the branch directly.
