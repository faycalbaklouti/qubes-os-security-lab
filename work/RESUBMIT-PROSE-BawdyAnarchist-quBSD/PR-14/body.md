The Xephyr clipboard broker treats a plain V keypress in a jail's window as Ctrl+V after the user has pressed Ctrl once since the broker started. For a moment that jail can then read the text the user copied in another jail, although the user never pasted. Insert after any Shift press works like Shift+Insert.

Security grounds: the attacker is a malicious program running in that jail as a client of its Xephyr nest. The program only has to ask for the clipboard right after the user presses V in its window. The leak crosses the clipboard isolation between jails. The [spec](https://github.com/BawdyAnarchist/quBSD/blob/74b1000243024ed5737639508d3816e5e7544424/c_code/xephyr-xclip-spec.md?plain=1#L123) says the combination of focus tracking and host-side key press validation "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action". The broker is optional: users build it and add it to xinitrc by hand, as its [header](https://github.com/BawdyAnarchist/quBSD/blob/74b1000243024ed5737639508d3816e5e7544424/c_code/xephyr-xclip.c#L1-L15) says. With it running, the leak also needs a copy from another jail within the copy lease and one Ctrl press since the broker started (copying with Ctrl+C counts). I reproduced it with the real broker on FreeBSD 14.5 (table below).

The [key-release branch](https://github.com/BawdyAnarchist/quBSD/blob/74b1000243024ed5737639508d3816e5e7544424/c_code/xephyr-xclip.c#L759-L773) sets the Ctrl and Shift flags to 1, as the press branch does, so they stay set after the first press. With this change, releasing Ctrl or Shift clears its flag again.

I tested `ff1a077`, and `main` still has the same broker. The test used two Xephyr nests and sent the host keys with xdotool. Each try copies text in one nest, focuses the other, sends the keys and asks for the clipboard there. Every case ran 3 times with the same result:

| Keys before the paste request | `ff1a077` | this PR |
|---|---|---|
| Ctrl+V | served | served |
| Ctrl pressed and released, then plain V | served | denied |
| Shift pressed and released, then Insert | served | denied |

The host display was Xvfb, not a real Xorg session, and no real jailed apps were involved. Scripts and full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

<details><summary>Before: ff1a077, sh clip-test.sh main</summary>

Both builds use the debug command from the file header (`cc -DDEBUG -Wall -Wextra -Werror -std=c11`) and compile without warnings with FreeBSD clang 21.1.8. Also used: FreeBSD 14.5-RELEASE-p5, Xvfb and Xephyr 21.1.26, xclip 0.13.99, xdotool 4.20260303.1.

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

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/clip-main.log

</details>

<details><summary>After: this PR, sh clip-test.sh fix</summary>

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

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/clip-fix.log

</details>

Refs #13

Models used: finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
