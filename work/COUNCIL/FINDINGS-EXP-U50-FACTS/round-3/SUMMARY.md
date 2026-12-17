# Council FINDINGS-EXP-U50-FACTS, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 52 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U50-FACTS/round-3/cut-docs.patch` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In its run in a virtual machine," WITH "In the virtual machine,"
- REPLACE "the user has to press Enter at the right moment" WITH "the user must press Enter at the right moment"
- REPLACE "Live: the same scripted test ran on Qubes OS 4.3.2 twice, on bare metal and in a KVM virtual machine." WITH "Live: the same scripted test ran on Qubes OS 4.3.2 on bare metal and in a KVM virtual machine."
- REPLACE "Where it comes from" WITH "Source"
- REPLACE "What an approval gives" WITH "Effect of approval"
- REPLACE "the rule of the published test; users write such rules themselves" WITH "a user-written rule for the published test"
- REPLACE "The device attachment prompt uses the same window, and it preselects the qube when only one qube can take the device. No test tried it." WITH "The device attachment prompt uses the same window and preselects the only eligible qube. It wasn't tested."
- REPLACE "With popups disabled, the approvals in the third row were of a prompt in plain view." WITH "With popups disabled, the third row shows approvals of a visible prompt."
- REPLACE "The earlier bare-metal run approved all 10 copies." WITH "All 10 copies were approved on bare metal."
- REPLACE "In a dom0 terminal, list the rules that preselect a target:" WITH "In dom0, list rules that preselect a target:"
- REPLACE "Turn popups off for each qube that such a rule names as a caller, then restart the qube:" WITH "Disable popups for each caller named by such a rule, then restart that qube:"
- REPLACE "With this setting, the popup never covered the prompt in 10 of 10 trials on Xfce." WITH "On Xfce, the prompt stayed visible in all 10 trials."
- REPLACE "The sys-usb input rules come from a Salt state, which writes its file again whenever it runs." WITH "The sys-usb Salt state rewrites the input rules each time it runs."
- DELETE "No fix exists. "
- REPLACE "The other finding is an Xfce bug: after the window manager restarts while the screen is locked, the lock screen is no longer drawn." WITH "On Xfce, restarting the window manager while the screen is locked reveals the desktop."
- REPLACE "The published [proof][proof] of the security finding comes from two later runs of one scripted test on Xfce." WITH "The published [proof][proof] covers two later runs of the same scripted test on Xfce."
- REPLACE "Only the proof is public. The audit and second check records remain unpublished, so unlinked results omit counts." WITH "Only the proof is public, so results from the audit and second check omit counts."
- REPLACE "The bug showed in dom0 and in the interface qube, where the VNC picture matched the screen capture, and again in the second check." WITH "Both checks reproduced the bug. It affected dom0 and the interface qube, where the VNC picture matched the screen capture."
- REPLACE "The tag is `bug:low` because no way is known for a qube, or for someone at the locked screen, to restart xfwm4." WITH "The tag is `bug:low` because neither a qube nor someone at the locked screen is known to be able to restart xfwm4."
- REPLACE "Checked: held up or matched known items" WITH "Checks and known issues"
- REPLACE "a qube showing a popup again and again while the screen was locked, then keys typed" WITH "a qube repeatedly showing a popup while the screen was locked, then keys typed"
- REPLACE "xfce4-session started it again within a second and framed the qube windows again." WITH "xfce4-session restarted it within a second and restored the window frames."
- REPLACE "What was audited, and how" WITH "Test environment and methods"
- REPLACE "the same system, with the stock `qubes-gui-daemon` 4.3.20 and with a build of [#193][pr193], restored to the stock package afterwards" WITH "the same system with stock `qubes-gui-daemon` 4.3.20 and a build of [#193][pr193]; stock package restored afterwards"

### Reader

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
