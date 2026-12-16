1. The audit found that a qube can hide a trusted confirmation prompt on KDE Plasma in dom0. A user pressing Enter can unknowingly approve the request. The advisory describes the impact, workarounds and limits of the testing.

2. Qubes OS 4.3.2 users running KDE Plasma on X11 in dom0 can approve a request they never saw when the policy preselects a target. The test demonstrated an unintended file transfer. The other policy examples weren't tested end to end.

3. The change adds an advisory, audit notes and supporting evidence. It documents workarounds but doesn't fix the underlying problem.

4. An existing feature request, qubes-issues#6768, already covers the general problem of qube windows obscuring trusted windows. The authors document this instance rather than file a duplicate.

5. I'd ask why the advisory says the second run widened the trigger when that run used test windows rather than real prompts. I'd also check that the severity assessment distinguishes demonstrated impact from the untested policy examples.

6. I would have skipped these sentences:

   > The second run widened the trigger and raised the rating from `sec:low` to `sec:mid`.

   > Where the two runs differ, the second run stands.

   > Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

7. There is no visible “Testing and verification” section. I'd open the linked proof instead to see the captured frames and understand which conclusions came from real prompts and which came from test windows.
