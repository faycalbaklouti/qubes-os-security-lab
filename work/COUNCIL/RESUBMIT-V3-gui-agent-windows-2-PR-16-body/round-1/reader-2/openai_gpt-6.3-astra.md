1. This is a low-priority bug fix in keyboard input handling. The agent should ignore keycodes that fall outside its keymap.

2. Not stated.

3. It ignores keycodes outside the keymap.

4. Not stated.

5. What happens when the agent receives an out-of-range keycode today? Can normal keyboard input trigger it? I'd check that the bounds check covers both key presses and releases and that the highest valid keycode still works.

6. None. Only the title was visible.

7. Yes. I'd want to see the failure before the fix and confirm that valid keyboard input still works. The supplied text doesn't show a testing section.
