`xephyr-xclip` sets `ctrl_dn` and `shift_dn` to 1 on key release as well as on key press, so they never go back to 0. After the user has pressed Ctrl once, a plain `v` typed into a focused Xephyr nest opens the paste gate like Ctrl+V does. A client in that nest that asks for CLIPBOARD right after the keystroke (within `PASTE_XI_MS`, 50 ms) gets the clipboard although the user never pasted. Shift and `Insert` behave the same way. This PR changes the two release assignments to 0.

Your commits `ac75170` to `ff1a077` already cover everything else this PR used to change. I dropped those hunks and rebased onto `ff1a077`, so the diff is now only these two lines. The old head also had a bug of its own: FreeBSD's `chflags` won't take `-R` together with `-h`, so its `exec.poststart` left appjails with no `schg` flags and at securelevel -1.

Tested on FreeBSD 14.5-RELEASE-p5 with Xvfb as the host display, two Xephyr nests and `xdotool`. Each try copies text in nest `:11`, focuses nest `:12`, sends the keys, and then requests CLIPBOARD from `:12`. Every case ran 3 times with the same result each time:

| Keys before the paste request | `ff1a077` | this PR |
|---|---|---|
| Ctrl+V | served | served |
| Shift+Insert | served | served |
| plain `v` (Ctrl never pressed) | denied | denied |
| Ctrl pressed and released, then `v` | served | denied |
| Shift pressed and released, then `Insert` | served | denied |

Both builds compile with `cc -Wall -Wextra -Werror -std=c11`. This used Xvfb, not a real Xorg session with jailed apps.

Record and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

<details><summary>Before: ff1a077</summary>

```text
== main: 44cd426aec295b9dcce7c5f835c9d556b8bb04547318f982c1428a607728a491 /root/xephyr-xclip.main
[main] no key pressed                     : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl+V (normal paste)              : PASTE_SERVED
[main] Shift+Insert (normal paste)        : PASTE_SERVED
[main] plain v, Ctrl never pressed        : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
[main] no key pressed                     : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl+V (normal paste)              : PASTE_SERVED
[main] Shift+Insert (normal paste)        : PASTE_SERVED
[main] plain v, Ctrl never pressed        : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
[main] no key pressed                     : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl+V (normal paste)              : PASTE_SERVED
[main] Shift+Insert (normal paste)        : PASTE_SERVED
[main] plain v, Ctrl never pressed        : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
```

</details>

<details><summary>After: this PR</summary>

```text
== fix: 84ee4afd7e72c8e9af7fb179f240b4f7d2e913f11b95a9c89afa3d6801e1411e /root/xephyr-xclip.fix
[fix] no key pressed                     : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Ctrl+V (normal paste)              : PASTE_SERVED
[fix] Shift+Insert (normal paste)        : PASTE_SERVED
[fix] plain v, Ctrl never pressed        : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Ctrl pressed+released, then plain v: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Shift pressed+released, then Insert: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] no key pressed                     : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Ctrl+V (normal paste)              : PASTE_SERVED
[fix] Shift+Insert (normal paste)        : PASTE_SERVED
[fix] plain v, Ctrl never pressed        : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Ctrl pressed+released, then plain v: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Shift pressed+released, then Insert: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] no key pressed                     : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Ctrl+V (normal paste)              : PASTE_SERVED
[fix] Shift+Insert (normal paste)        : PASTE_SERVED
[fix] plain v, Ctrl never pressed        : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Ctrl pressed+released, then plain v: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Shift pressed+released, then Insert: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
```

</details>

Refs #13

Written with AI assistance.
