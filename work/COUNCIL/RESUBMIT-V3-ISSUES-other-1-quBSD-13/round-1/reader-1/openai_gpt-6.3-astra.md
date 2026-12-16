1. The optional `xephyr-xclip` daemon lets a focused jail read another jail's clipboard without an intentional paste. It remembers Ctrl and Shift as pressed even after the user releases them, so ordinary typing can authorize a paste.

2. Users running `xephyr-xclip` can expose copied text to an untrusted application in another jail. A normal Ctrl+C copy followed by typing `v` in that application's window can be enough.

3. PR #14 clears both modifier flags on key release by changing two assignments from 1 to 0.

4. The release handler currently sets the flags instead of clearing them. Correcting those assignments restores the intended distinction between ordinary typing and a paste shortcut.

5. I'd check that both plain `v` and `Insert` are denied after releasing their respective modifiers, and that genuine Ctrl+V and Shift+Insert pastes still work. I'd also ask how the reproducer meets the 50 ms deadline. Running the command manually after typing `v` seems impractical.

6. I would have skimmed the following sentences because they concern earlier findings unrelated to the clipboard bug:

   > The original items 1, 2, 4 and 5 are fixed on main by b934f99, ead4e21, ff1a077, d2f7fdf, 2f23ecd and e1a07c9.

   > Two low-priority points are still open.

   > First, exec.poststart still runs `chflags -fR schg` from the host on native paths inside the jail root without a symlink check ([exec.poststart#L32-L37](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/usr/local/libexec/qubsd/exec.poststart#L32-L37)).

   > See the question in the 12 Dec comment.

   > Second, ops.sh mounts VM zvols with `-o rw` and no `nosuid,noexec`, which is hardening only.

7. Yes. I'd want to see how the timing was controlled, whether both modifier paths were tested, and whether legitimate pastes still worked after the fix.
