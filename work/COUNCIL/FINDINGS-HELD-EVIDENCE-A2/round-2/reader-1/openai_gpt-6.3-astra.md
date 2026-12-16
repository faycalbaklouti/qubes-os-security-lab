1. This page documents six audit findings that were held on 12 December because the evidence was incomplete. It explains what subsequent checks confirmed, which earlier claims were withdrawn, and why none of the six is presented as a demonstrated security issue.

2. Network qubes can miss two IPv6 limits, and users who change a disposable template can get a preloaded disposable with old settings. Backup verification can hang, Split Browser can reopen unwanted bookmarks, and an upgrade can stop on a device without interfaces. The page also describes ownership and file path handling problems, but the effect on users during a real template switch remains unverified.

3. It adds an evidence record for each finding, including the tested versions, links to available proof, corrections to earlier reports and limits of the tests. It changes no software.

4. The evidence doesn't support the original security claims. Maintainers asked that bugs reported by users take priority over non-security bugs found by code analysis, so these findings stay in the tracker.

5. I'd check that the linked records support each verdict, especially where the original output is missing. I'd also ask why the FIFO hang is described as an established result after the live log was withdrawn and the harness left no output. Does the opening statement that five findings are small bugs distinguish confirmed bugs from reports that still lack reproducible evidence?

6. I would have skimmed these sentences because they repeat information in the table or describe the audit process rather than the findings:

   - “The findings come from four audits: U6 on network qubes, U7 on policy and cross-component chains, U8 on Mirage, backups and split tools, and U12 on templates and contrib packages.”
   - “The verifier's corrections take precedence.”
   - “The verifier proposed each tag, or the finder if unverified.”
   - “U7-02: the verifier confirmed the bug and rejected the patch, as its [record][p-u7] describes.”
   - “U8-03: the live log of the verifier was withdrawn, and its `sec:mid` proposal wasn't taken up.”
   - “The U8 verifier mostly used the finder's model family.”
   - “The submission reviewer used another family.”
   - “Models used: the U6 audit sessions ran on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.”
   - “Claude Fable 5.2 found U7-02, and Gemini 4 Carbon found the U8 and U12 findings.”
   - “Verification by Gemini 4 Carbon for U7-02, by Gemini 4 Neon and Claude Opus 5.5 for U8, and by Claude Opus 5.5 for U12-04.”
   - “Submission review for U8 by Claude Opus 5.5.”
   - “The later audits that their records name made the reruns.”
   - “Text by Claude Opus 5.5, text review by GPT 6.3 Astra.”

7. There is no “Testing and verification” fold in the rendered text. I would open one if it contained the evidence behind the verdicts, especially the distinction between live results, harness reports and withdrawn results.
