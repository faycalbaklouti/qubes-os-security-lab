# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408/round-1/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on a fresh 4.3.2 install with the box unticked: the policy allowed sys-usb keyboard input, and dom0 logged the sys-usb keyboard connection as allowed." WITH "On a fresh 4.3.2 install with the box unticked, dom0 logged the sys-usb keyboard connection as allowed."
- REPLACE "This affects graphical initial setup on machines where a USB keyboard is detected, because the box then starts ticked." WITH "Graphical initial setup ticks the box when it detects a USB keyboard."
- DELETE "itself "
- REPLACE "the apply step of initial setup saves the mouse choice but not the keyboard choice. The value set at startup, which is ticked whenever a USB keyboard is detected, therefore always wins. The keyboard choice has not been saved since the option was added in QubesOS/qubes-anaconda-addon#15." WITH "initial setup saves the mouse choice but keeps the keyboard default. It has ignored the keyboard choice since QubesOS/qubes-anaconda-addon#15 introduced it."
- REPLACE "Fix: QubesOS/qubes-anaconda-addon#30. It has the full explanation and the before/after test." WITH "Fix: QubesOS/qubes-anaconda-addon#30 (full explanation and before/after test)."
- REPLACE "Systems already installed with the box unticked keep the allow line and kernel options until someone changes them by hand." WITH "Existing installs with the box unticked need manual changes to the allow line and kernel options."
- DELETE "This is what the fixed setup writes."

### Reader

1. **What is this about?** Qubes initial setup ignores the user's choice to disable automatic USB keyboard acceptance. A compromised sys-usb can consequently send keyboard input to dom0 despite the user explicitly opting out.

2. **What goes wrong today, and for whom?** Users who install Qubes OS 4.3.2 with a USB keyboard attached, enable sys-usb and untick automatic keyboard acceptance still get an allow policy. The kernel option to hide all USB controllers is also missing. The reporter confirmed that dom0 allowed the connection, but didn't test actual keystrokes.

3. **What does the change do?** The linked fix makes initial setup honor the keyboard choice. Existing installations still require manual correction.

4. **Why this approach?** Initial setup already saves the mouse choice but retains the keyboard default. Saving the keyboard choice addresses the cause directly.

5. **What would you check or ask before merging?** I'd check that both checkbox states produce the intended policy and kernel options, that text-mode setup retains its intended defaults, and that users who accept USB keyboards can still type after reboot. I'd also ask why the workaround covers only the policy when the limitation says existing installations need kernel changes too.

6. **Which sentences would you skim or skip?**
   - “It has ignored the keyboard choice since QubesOS/qubes-anaconda-addon#15 introduced it.”
   - “Written with AI assistance: an AI agent ran the install tests and wrote this text, and no person checked them by hand.”

7. **Would you open "Testing and verification"?** Yes, on the linked PR. The issue itself only has a collapsed “Decisive trace (stock install, box unticked)” section. I'd want to see the corrected policy and kernel command line after reboot, along with the regression check for users who keep the box ticked.
