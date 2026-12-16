# Council RESUBMIT-V3-ISSUES-other-1-quBSD-13, round 2 (prose, BawdyAnarchist/quBSD), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 27 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-quBSD-13/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An app in an untrusted jail can get text the user copied in another jail's Xephyr window without the user pasting, which breaks the clipboard isolation between jails." WITH "An app in an untrusted jail can read text copied in another jail's Xephyr window without a user paste."
- REPLACE "I reproduced this on FreeBSD 14.5 with two Xephyr nests, and the other nest's copy was served in all 3 runs." WITH "The other nest's copy was served in all 3 runs."
- REPLACE "The only precondition was that Ctrl (or Shift) had been pressed and released once since `xephyr-xclip` started." WITH "Ctrl or Shift must have been pressed and released once since `xephyr-xclip` started."
- REPLACE "This requires the optional `xephyr-xclip` daemon. Any Ctrl+C copy counts as the Ctrl press." WITH "The daemon is optional. Ctrl+C counts as the Ctrl press."
- DELETE ", as the test script does,"
- REPLACE "On XI_RawKeyRelease, lines 771 and 773 set `ctrl_dn` and `shift_dn` to 1 instead of 0, so once set, the flags never clear" WITH "On XI_RawKeyRelease, `ctrl_dn` and `shift_dn` are set to 1 instead of 0, so they never clear"
- REPLACE "PR #14 changes both assignments to 0 and has the test results." WITH "PR #14 sets both to 0 and includes test results."
- REPLACE "I ran this on FreeBSD 14.5, with Xvfb as the host display and two Xephyr nests driven by xdotool. I ran each case 3 times on main (ff1a077) and with #14:" WITH "On FreeBSD 14.5, I used Xvfb as the host display and xdotool to drive two Xephyr nests. Each case ran 3 times on main (ff1a077) and with #14:"

### Reader

1. The optional `xephyr-xclip` daemon can mistake an ordinary keystroke for a paste. A focused jail can then read text copied in another jail without the user choosing to paste it.

2. Users running the daemon can expose clipboard contents to an untrusted app. Once Ctrl or Shift has been pressed and released, typing `v` or pressing `Insert` can allow a read within 50 ms of the keypress and 20 seconds of copying.

3. PR #14 clears the corresponding Ctrl or Shift flag on key release.

4. The release handler currently sets the flag to 1, so the daemon keeps treating the modifier as pressed. Clearing it on release fixes that state directly.

5. I'd check that both plain keys are denied after modifier release, that Ctrl+V and Shift+Insert still work, and that releasing one of two held Ctrl or Shift keys behaves correctly.

6. I would have skimmed these sentences:
   - “The other nest's copy was served in all 3 runs.”
   - “The other items of the first report are fixed on main, except the two low-priority points in the 12 Dec comment.”
   - “Written with AI assistance: the AI found the bug, ran the tests on FreeBSD 14.5 and wrote this text.”
   - “No person re-ran the steps by hand.”

7. Yes. I'd want to see whether the tests covered both modifier paths and legitimate pastes, and whether the failure disappeared under the same timing conditions after the fix.
