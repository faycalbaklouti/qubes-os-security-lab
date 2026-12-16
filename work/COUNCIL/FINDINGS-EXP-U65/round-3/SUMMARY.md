# Council FINDINGS-EXP-U65, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 46 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U65/round-3/cut-docs.patch` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Other versions were not tested."
- DELETE "The prompt stayed in view in 2 of 2 runs."
- DELETE "No fix exists."
- DELETE "KDE Plasma isn't the default desktop of Qubes OS."
- DELETE ", installed as the Qubes KDE guide describes"
- REPLACE "The second run repeated the focus and stacking questions on another test system" WITH "The second run rechecked focus and stacking on another test system"
- REPLACE "The grouped task manager entry still lists each window with its `[qube]` prefix and the mark of its qube." WITH "The grouped entry still lists each window with its `[qube]` prefix and qube mark."
- REPLACE "In each of the 16 approved runs, the 10 hidden approvals and the 6 with the prompt in view," WITH "In all 16 approved runs (10 hidden, 6 visible),"
- REPLACE "the dom0 journal lines of the run say" WITH "the dom0 journal says"
- REPLACE "the virtual keyboard of the virtual machine" WITH "the VM's virtual keyboard"
- REPLACE "The refused paste in the clipboard check showed no notice." WITH "The refused paste showed no notice."
- REPLACE "One host-side script of the second run, which only set up access to its lab, is left out." WITH "The second run omits one host script used only for lab access."

### Reader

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
