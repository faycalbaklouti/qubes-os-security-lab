# Council FINDINGS-EXP-U50-FACTS, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 44 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U50-FACTS/round-2/cut-docs.patch` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Folder `02`, MEDIUM (`sec:mid`), as this tracker classifies it:" WITH "Tracker: folder `02`, MEDIUM (`sec:mid`):"
- REPLACE "Live, in two runs of one scripted test: one on a bare-metal Qubes OS 4.3.2 system, and one on Qubes OS 4.3.2 in a KVM virtual machine." WITH "The same scripted test ran on Qubes OS 4.3.2 twice: on bare metal and in a KVM virtual machine."
- REPLACE "What the qube gains depends on the rule:" WITH "The rule determines what the qube gains:"
- DELETE "The order doesn't matter either."
- REPLACE "These are the trials of the virtual machine run, with Enter pressed 1.4 s after the prompt took the focus." WITH "The table shows the virtual machine run. Enter was pressed 1.4 s after the prompt took focus."
- DELETE "With popups disabled and the popup shown first, the prompt was in plain view when Enter approved it."
- REPLACE "In the earlier bare-metal run of the same test, all 10 copies were approved." WITH "The earlier bare-metal run approved all 10 copies."
- REPLACE "The qube's own menus and tooltips then open as normal windows too. The test didn't check how they behave." WITH "The qube's menus and tooltips also open as normal windows. Their behaviour wasn't tested."
- REPLACE "The links point to the upstream commits read on 17 December 2026." WITH "Upstream commits checked on 17 December 2026."
- REPLACE "Those records aren't published yet, and the [audit notes][notes] give the results." WITH "The [audit notes][notes] report these unpublished results."
- DELETE "The remaining checks held up or matched known items."
- REPLACE "An interface qube was formerly called a GUI domain." WITH "An interface qube was once called a GUI domain."
- REPLACE "A red qube played the compromised qube and a black qube the target." WITH "The red qube played the attacker and the black qube the target."
- REPLACE "That proof is the only published record of this audit. The records of its own runs and of the second check aren't published yet, so results below without a link are given without numbers." WITH "Only the proof is public. The audit and second check records remain unpublished, so unlinked results omit counts."
- DELETE "The second check read the audit's logs and captures, read the source, and tested the stacking with plain windows."
- REPLACE "The [advisory][adv91-impact] lists each with its source." WITH "The [advisory][adv91-impact] lists their sources."
- REPLACE "These checks have no public record yet, except where a row links one." WITH "Only linked records are public."
- REPLACE "installed from the Qubes dom0 repository and removed afterwards; the package list was the same before and after" WITH "installed from the Qubes dom0 repository, then removed; the original package list was restored"
- REPLACE "KSM merges identical memory pages. It doesn't change which window gets the focus or how windows stack." WITH "KSM merges identical memory pages without changing window focus or stacking."

### Reader

1. The advisory describes how a user can unknowingly approve a qrexec request while a compromised qube hides the confirmation prompt. The accompanying audit records the evidence, a separate Xfce lock-screen bug, and the results of checks on other desktops.

2. Qubes OS 4.3.2 users with Xfce and a policy that preselects a target can approve a request they never saw. Separately, an Xfce window manager restart while the screen is locked can expose the desktop, although the locker retains keyboard and mouse control.

3. The change adds advisory 91 and the audit notes. It documents affected configurations, a tested workaround, its limitations and the available evidence. It doesn't fix either bug.

4. The advisory gives users something they can do while the upstream design question remains open. The audit notes distinguish the published Xfce results from the unpublished observations and explain why existing pull requests don't resolve the problem.

5. I'd check three things before merging:
   - Does the opening claim of 10 fully covered approvals clearly refer to the virtual machine run? The bare-metal checker confirmed coverage in only eight trials.
   - Is the distinction between the published test rule, the unpublished Whonix result and the untested USB rules clear enough to support the severity rating?
   - Will readers understand that the workaround restores visibility but doesn't necessarily prevent approval? The table shows five approvals with popups disabled.

6. I would have skimmed these sentences:

   - “So the qube gets past the user's decision in the prompt.”
   - “The audit rated it `sec:low`, and its second check raised it to `sec:mid` because the sys-usb mouse rule preselects dom0 by default.”
   - “An interface qube was once called a GUI domain.”
   - “The red qube played the attacker and the black qube the target.”
   - “Where the two differ, the second check stands.”
   - “Only linked records are public.”
   - “KSM merges identical memory pages without changing window focus or stacking.”
   - “Models used: finding and audit tests by Claude Opus 5.5, second check by Gemini 4 Neon and Gemini 4 Carbon, proof runs by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, text review by GPT 6.3 Astra.” (Both occurrences.)

7. There's no “Testing and verification” fold in the supplied text. I'd open the linked proof to check the captures and reconcile the two runs, particularly the two bare-metal trials where the checker crashed.
