An app in an untrusted jail can get text the user copied in another jail's Xephyr window without the user pasting, which breaks the clipboard isolation between jails. The app requests CLIPBOARD from its own display right after the user types a plain `v` or `Insert` in its window. On FreeBSD 14.5, the other nest's copy was served in all 3 runs. The only precondition was that Ctrl (or Shift) had been pressed and released once since `xephyr-xclip` started.

This requires the optional `xephyr-xclip` daemon. Any Ctrl+C copy counts as the Ctrl press. Only the focused nest can receive the copy, within 50 ms of the keypress and 20 seconds of copying. This violates [xephyr-xclip-spec.md line 123](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123), which says the daemon should prevent "a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action."

Steps:

1. Start a host X display with two Xephyr nests (:11 and :12) and start `xephyr-xclip`.
2. In :11, copy some text with Ctrl+C.
3. Focus the :12 window, press and release Ctrl, then type a plain `v`.
4. Right after the key, run `DISPLAY=:12 xclip -o -selection clipboard`.

Expected: the request is denied, since Ctrl isn't held.
Actual: the text copied in :11 is printed in :12.

On XI_RawKeyRelease, lines 771 and 773 set `ctrl_dn` and `shift_dn` to 1 instead of 0, so once set, the flags never clear ([xephyr-xclip.c#L769-L774](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L769-L774)). PR #14 changes both assignments to 0 and has the test results. Until it's merged, don't run the daemon. This affects main up to 19a380f, the current head.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on FreeBSD 14.5, with Xvfb as the host display and two Xephyr nests driven by xdotool. I ran each case 3 times on main (ff1a077) and with #14:

- Ctrl pressed and released, then plain `v`: main served, fix denied
- Shift pressed and released, then plain `Insert`: main served, fix denied
- plain `v`, Ctrl never pressed: denied on both
- Ctrl+V and Shift+Insert: served on both

I didn't test jailed GUI apps under Xorg. I installed quBSD by hand. The scripts, logs and environment are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md).

</details>

The original items 1, 2, 4 and 5 are fixed on main by b934f99, ead4e21, ff1a077, d2f7fdf, 2f23ecd and e1a07c9. Two low-priority points are still open. First, exec.poststart still runs `chflags -fR schg` from the host on native paths inside the jail root without a symlink check ([exec.poststart#L32-L37](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/usr/local/libexec/qubsd/exec.poststart#L32-L37)). See the question in the 12 Dec comment. Second, ops.sh mounts VM zvols with `-o rw` and no `nosuid,noexec`, which is hardening only.

Written with AI assistance: the AI found the bug, ran the tests on FreeBSD 14.5 and wrote this text. No person re-ran the steps by hand.
