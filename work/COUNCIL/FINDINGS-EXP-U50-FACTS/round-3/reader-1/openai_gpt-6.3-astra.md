1. The advisory documents how a compromised qube can hide a qrexec confirmation prompt while the prompt still receives keyboard input. The accompanying audit covers several desktops and reports a separate bug that exposes the contents of a locked Xfce desktop after the window manager restarts.

2. Qubes OS 4.3.2 users can unknowingly approve a request when a policy rule preselects the target. The published evidence covers Xfce with a custom file-copy rule. The effects listed for USB input devices were not tested. The separate lock-screen bug exposes the desktop visually, but the locker retains keyboard and mouse input.

3. It adds advisory 91 and the audit notes, with links to the published evidence, instructions for checking whether a system is affected, and a tested Xfce workaround. It doesn't change Qubes OS code or provide a permanent fix.

4. The underlying window-stacking problem already has an upstream feature request. The workaround keeps the confirmation prompt visible, and the audit explains why the two existing GUI daemon pull requests don't resolve this case.

5. I'd check that the published proof supports the distinction between ten approvals and eight confirmed instances of full coverage on bare metal. I'd also ask why the advisory sits outside the threat-model folder despite its security classification, and whether the unpublished Whonix and lock-screen results will get supporting evidence. The classification table explains the severity but not the folder choice.

6. I would have skimmed these sentences:

   - “So the qube gets past the user's decision in the prompt.”
   - “The published test used only its own rule.”
   - “Both checks reproduced the bug.”
   - “KSM merges identical memory pages without changing window focus or stacking.”
   - “Models used: finding and audit tests by Claude Opus 5.5, second check by Gemini 4 Neon and Gemini 4 Carbon, proof runs by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, text review by GPT 6.3 Astra.” (Both documents.)
   - “Written with AI assistance.” (Both documents.)

7. Yes, but there's no “Testing and verification” fold in the supplied text. I'd open the linked proof to see the full-screen captures and check how the two incomplete bare-metal measurements were recorded.
