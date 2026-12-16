# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408-hold, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408-hold/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on a fresh 4.3.2 install with the box unticked: the policy allowed sys-usb keyboard input, and dom0 logged the sys-usb keyboard connection as allowed." WITH "On a fresh 4.3.2 install with the box unticked, the policy allowed sys-usb keyboard input and dom0 logged the connection as allowed."
- REPLACE "Graphical initial setup ticks the box when it detects a USB keyboard. Text-mode initial setup has no keyboard option." WITH "Graphical setup ticks the box when it detects a USB keyboard. Text mode has no keyboard option."
- REPLACE "Install Qubes OS 4.3.2 on a machine with a USB keyboard attached." WITH "Install Qubes OS 4.3.2 with a USB keyboard attached."
- REPLACE "Cause: initial setup saves the mouse choice but keeps the keyboard default. It has ignored the keyboard choice since QubesOS/qubes-anaconda-addon#15 introduced it." WITH "Cause: since QubesOS/qubes-anaconda-addon#15 introduced the keyboard choice, initial setup has saved the mouse choice but kept the keyboard default."
- REPLACE "Limitation: the fix changes initial setup only. Existing installs with the box unticked need manual changes to the allow line and kernel options." WITH "The fix only affects initial setup. Existing installs with the box unticked need manual changes to the allow line and kernel options."
- REPLACE "On the fixed install, dom0 denied the keyboard request under this rule" WITH "On the fixed install, dom0 denied the request"

### Reader

1. Qubes OS 4.3.2 ignores the user's choice to disable automatic USB keyboard acceptance during initial setup. The resulting policy still lets sys-usb send keyboard input to dom0.

2. Users who install with a USB keyboard attached, enable sys-usb and explicitly untick the keyboard option get a more permissive policy than they requested. A compromised sys-usb could send input to dom0. The report confirms that dom0 allowed the connection, but actual keystroke delivery wasn't tested.

3. The linked fix makes initial setup honor the keyboard choice. It doesn't correct existing installations.

4. Setup already saves the mouse choice but retains the keyboard default. Saving the keyboard choice at the same point would address the cause.

5. I'd check that the fix produces the expected policy and kernel options with the box unticked, that USB keyboards still work with it ticked, and that text mode retains its intended behavior. I'd also ask whether the policy-only workaround is sufficient, since the report says existing installations need both changes.

6. I'd have skimmed these sentences:
   - “Graphical setup ticks the box when it detects a USB keyboard.”
   - “Text mode has no keyboard option.”
   - “Written with AI assistance: an AI agent ran the install tests and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open “Decisive trace (stock install, box unticked)” to check the connection log, then follow the linked PR for the before/after results.
