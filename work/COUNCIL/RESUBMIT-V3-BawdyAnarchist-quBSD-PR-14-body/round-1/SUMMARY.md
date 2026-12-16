# Council RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body, round 1 (prose, BawdyAnarchist/quBSD), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 29 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 2 | 29 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A malicious program in a jail's Xephyr display, while that display has the focus, can read text the user copied in another jail's display without the user pasting it." WITH "A malicious program in a jail's focused Xephyr display can read text copied in another jail's display without the user pasting it."
- REPLACE "The broker is there to stop exactly this: its spec says the host-keyboard check" WITH "The broker's spec says the host-keyboard check"
- REPLACE "It needs the optional `xephyr-xclip` broker to be running and Ctrl to have been pressed once since the broker started, and any Ctrl+C counts." WITH "This requires the optional `xephyr-xclip` broker to be running and at least one Ctrl press since it started. Any Ctrl+C counts."
- REPLACE "I reproduced this with the real broker: a second Xephyr display" WITH "With the real broker, a second Xephyr display"
- REPLACE "The broker follows Ctrl and Shift through the host display's raw XI2 key events." WITH "The broker tracks Ctrl and Shift via raw XI2 key events on the host display."
- REPLACE "sets both flags to 1, the same as the press branch, so after the first press they never clear." WITH "sets both flags to 1 like the press branch, so they never clear after the first press."
- REPLACE "From then on the broker treats Ctrl as held, and a plain `v` counts as Ctrl+V. Shift+Insert has the same mistake." WITH "The broker then treats Ctrl as held, so a plain `v` counts as Ctrl+V. The same applies to Shift+Insert."
- REPLACE "The release branch now sets both flags to 0, so each one clears when its key goes up." WITH "Releasing either key now resets its flag to 0."
- REPLACE "On `ff1a077`, Ctrl then a plain `v` was served in 3 of 3 runs, and so was Shift then `Insert`; with the fix, both were denied in 3 of 3." WITH "On `ff1a077`, Ctrl then plain `v` and Shift then `Insert` were both served in all 3 runs. With the fix, both were denied in all 3."
- REPLACE "Ctrl+V and Shift+Insert were served on both builds, and a plain `v` with no Ctrl press was denied on both." WITH "Both builds served Ctrl+V and Shift+Insert and denied a plain `v` with no Ctrl press."

### Reader

1. The optional clipboard broker can let a focused jail read text copied in another jail without the user pasting it. The broker remembers Ctrl and Shift as pressed even after the user releases them.

2. Users running `xephyr-xclip` can expose recently copied text to a malicious program in another jail. An ordinary keystroke can count as a paste because the broker still considers a modifier held.

3. Releasing Ctrl or Shift now clears the corresponding flag.

4. The broker already tracks host keyboard events to distinguish deliberate pastes from unsolicited requests. Correcting the release handler restores that intended behavior.

5. I'd check that both legitimate paste shortcuts still work, that releasing either modifier prevents an unintended paste, and that holding both left and right Ctrl or Shift behaves correctly.

6. I would have skimmed these sentences:
   - “The broker's spec says the host-keyboard check "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" ([spec](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123)).”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests in a FreeBSD 14.5 VM, with no manual check recorded.”

7. Yes. The visible text describes the failure with the real broker, but I'd open the fold to see the post-fix results and confirm that deliberate pastes still work.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR changes how `xephyr-xclip` tracks Ctrl and Shift. The title classifies it as a low-priority security fix.

2. Not stated.

3. It resets the tracked Ctrl and Shift state when the keys are released.

4. Not stated.

5. When does the modifier state get stuck? What security boundary does that affect? I'd check that releasing one modifier while holding the other still works and that normal clipboard shortcuts behave as before.

6. None.

7. Yes. I'd want to see the original failure, the demonstrated security impact and the same sequence after the fix.
