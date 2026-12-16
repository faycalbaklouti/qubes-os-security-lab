1. This records what the audit established about six findings held back on 12 December. It explains why they stayed in the tracker, which earlier claims were withdrawn, and how much evidence survives for each finding.

2. People using network hardening, preloaded disposables, backup verification, Split Browser, the in-place upgrade tool or template switching may encounter the behaviours listed in the table. The evidence varies: some were observed on real systems, while others were reported only from a harness. The effect of the Nautilus path bug on users is not stated.

3. It documents the findings, their corrected classifications, the versions checked and the available evidence. It makes no software changes.

4. The authors want readers to distinguish confirmed bugs from documented behaviour and claims that the available evidence doesn't support. They kept the findings in the tracker because maintainers asked them to prioritise problems reported by users.

5. I'd ask whether the opening claim that none is a security issue is stronger than the evidence warrants. I'd also ask why the backup hang is classified as documented behaviour alongside the passphrase limitation, and how the opening count of four small bugs relates to the five `bug:low` rows. I'd check that the linked records support the verdicts and clearly identify missing or withdrawn evidence.

6. I would have skimmed these sentences:

   > Four audits covered these areas: U6 on network qubes, U7 on policy and cross-component chains, U8 on Mirage, backups and split tools, and U12 on templates and contrib packages.

   > The verdicts include the verifier's corrections, listed below.

   > The submission reviewer also found the patch larger than a maintainer would want.

   > The terms follow the coverage page.

   > Models used: the U6 audit sessions ran on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.

   > Claude Fable 5.2 found U7-02, and Gemini 4 Carbon found the U8 and U12 findings.

   > Verification by Gemini 4 Carbon for U7-02, by Gemini 4 Neon and Claude Opus 5.5 for U8, and by Claude Opus 5.5 for U12-04.

   > Submission review for U8 by Claude Opus 5.5.

   > The later audits that their records name made the reruns.

7. There is no “Testing and verification” fold in the rendered text. I'd open the linked evidence for the disputed classifications, particularly where the original log was withdrawn or the harness retained no output.
