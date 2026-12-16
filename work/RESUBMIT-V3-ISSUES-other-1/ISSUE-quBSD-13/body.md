An app in an untrusted jail can read text copied in another jail's Xephyr window without a user paste, which breaks the clipboard isolation between jails. The app requests CLIPBOARD from its own display right after the user types a plain `v` or `Insert` in its window. I reproduced this on FreeBSD 14.5 with two Xephyr nests, and the other nest's copy was served in all 3 runs. Ctrl or Shift must have been pressed and released once since `xephyr-xclip` started.

This needs the optional `xephyr-xclip` daemon. Ctrl+C counts as the Ctrl press. Only the focused nest can receive the copy, within 50 ms of the keypress and 20 seconds of copying. This violates [xephyr-xclip-spec.md line 123](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123), which says the daemon should prevent "a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action."

Steps:

1. Start a host X display with two Xephyr nests (:11 and :12) and start `xephyr-xclip`.
2. In :11, copy some text with Ctrl+C.
3. Focus the :12 window and run the key and the request back to back so the request comes within 50 ms of the key: `xdotool key ctrl; sleep 0.3; xdotool key v; xclip -o -selection clipboard -display :12`

Expected: the request is denied, since Ctrl isn't held.
Actual: the text copied in :11 is printed in :12.

On XI_RawKeyRelease, `ctrl_dn` and `shift_dn` are set to 1 instead of 0, so they never clear ([xephyr-xclip.c#L769-L774](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L769-L774)). PR #14 sets both to 0 and includes test results. Until it's merged, don't run the daemon. This affects main up to 19a380f, the current head.

<details><summary><strong>Testing and verification</strong></summary>

On FreeBSD 14.5, I used Xvfb as the host display and xdotool to drive two Xephyr nests. Each case ran 3 times on main (ff1a077) and with #14:

- Ctrl pressed and released, then plain `v`: main served, fix denied
- Shift pressed and released, then plain `Insert`: main served, fix denied
- plain `v`, Ctrl never pressed: denied on both
- Ctrl+V and Shift+Insert: served on both

I didn't test jailed GUI apps under Xorg. I installed quBSD by hand. The scripts, logs and environment are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a2a079081ef079de218e89360f808d807e937a5/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md).

</details>

The other items of the first report are fixed on main, except the two low-priority points in the 12 Dec comment.

Written with AI assistance: the AI found the bug, ran the tests on FreeBSD 14.5 and wrote this text. No person re-ran the steps by hand.
