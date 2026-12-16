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
