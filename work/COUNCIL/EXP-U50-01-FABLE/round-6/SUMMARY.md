# Council EXP-U50-01-FABLE, round 6 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 40 s |
| reader comment.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment.md

Cut text: `/srv/lanes/council/EXP-U50-01-FABLE/round-6/cut-comment.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I tested it with Xfce and the rule" WITH "On Xfce, I used"
- REPLACE "KDE Plasma on X11 behaves the same when KWin gives the covered prompt the focus. Enter approved it in all 10 such trials." WITH "On KDE Plasma with X11, Enter approved all 10 covered prompts that KWin focused."
- REPLACE "I didn't try this workaround on KDE." WITH "Untested on KDE."
- REPLACE "With it, menus and tooltips of that qube open as normal windows." WITH "The qube's menus and tooltips then open as normal windows."
- REPLACE "I found that by reading the source and haven't tested it." WITH "That's from the source, not a live test."
- REPLACE "I tested neither design, on Xfce or on KDE." WITH "Neither design was tested on Xfce or KDE."
- REPLACE "Which layer would you want this in: qubes-guid, the policy agent, or somewhere else, such as the window manager?" WITH "Where should this go: qubes-guid, the policy agent, the window manager or elsewhere?"
- REPLACE "The popup was shown before the call or right after the prompt took focus, and the checker pressed Enter 1.4 s after the prompt took focus." WITH "The checker pressed Enter 1.4 s after the prompt took focus."

### Reader

1. A compromised qube can hide a dom0 confirmation prompt behind its own popup while the prompt still receives keyboard input. The author reproduced unintended approvals on Xfce and KDE and asks which component should prevent them.

2. Users can approve a qrexec call without seeing the prompt if the policy preselects a target and they press Enter after the one-second delay. The stock sys-usb mouse policy is a potentially affected configuration, but the author didn't test that call. The default file-copy and open-in-VM policies are unaffected.

3. No patch is proposed for merging. The comment describes a tested Xfce workaround and two possible fixes: keeping the prompt above qube popups or restarting the confirmation delay whenever the prompt is obscured.

4. Keeping the prompt visible addresses the underlying UI problem, but the author questions whether qubes-guid can reliably enforce it. The policy agent could independently prevent accidental approval, at the cost of additional X11 logic and leaving the prompt hidden.

5. I'd ask which component should own the visibility guarantee, whether the reported impact on the stock sys-usb policy has been confirmed, and how the chosen fix affects ordinary confirmation prompts, menus and tooltips on both desktops. Neither proposed fix has been tested yet.

6. I would have skimmed these sentences:

   > The proof has the logs, full-screen captures and test scripts.

   > Written with AI assistance (finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, design analysis by Claude Fable 5.2 and Claude Opus 5.5, tests by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).

7. There is no "Testing and verification" section. I'd open "Test runs (stock R4.3, Xfce)" to see the evidence that the prompt was simultaneously covered and focused when approval occurred. I'd also want the full-screen captures, but the proof link still contains `TRACKER_SHA`.
