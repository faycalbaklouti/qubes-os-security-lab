An app in an untrusted jail can read text copied in another jail without the user pasting it. The optional `xephyr-xclip` broker shares the clipboard across the Xephyr nests of the jails. Its [spec](https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip-spec.md?plain=1#L123) says a focused jail gets the clipboard only after a real paste. After the user presses and releases Ctrl once, which Ctrl+C already does, every plain `v` typed into the jail's window counts as a paste, and after Shift, every plain `Insert` does. The app in the focused jail then only has to ask for the clipboard within 50 ms of such a key, while the copy is less than 20 seconds old ([code](https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip.c#L169)). The bug affects only setups that run the broker: the installer doesn't build it, and the [file header](https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip.c#L4) says to add it to xinitrc by hand. I tested `main` at ff1a077 on FreeBSD 14.5, with Xvfb as the host display, two Xephyr nests and xdotool. After Ctrl was pressed and released, a plain `v` let the second nest read the text copied in the first, in 3 of 3 runs. I didn't test jailed apps on a real Xorg desktop.

On 54b18b3 the broker is unchanged. Its key-release handler still sets the Ctrl and Shift flags to 1 instead of 0 ([lines 769-773](https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip.c#L769-L773)), so it treats both keys as held from their first press on. #14 fixes this and has the test results.

<details><summary>xephyr-xclip at ff1a077, first of the 3 runs</summary>

```text
== main: 44cd426aec295b9dcce7c5f835c9d556b8bb04547318f982c1428a607728a491 /root/xephyr-xclip.main
[main] no key pressed                     : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl+V (normal paste)              : PASTE_SERVED
[main] Shift+Insert (normal paste)        : PASTE_SERVED
[main] plain v, Ctrl never pressed        : denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/clip-main.log

</details>

<details><summary>The six problems of the original report (7e92efc), on main at 54b18b3</summary>

| # | Problem | State |
|---|---|---|
| 1 | `qb-cmd` passed the jail's login shell to host-root `eval` | fixed in b934f99 and ead4e21 |
| 2 | jail `/compat` names reached host-root `eval`, and host `chflags` followed symlinks in the jail | `eval` fixed in ff1a077, and d2f7fdf skips a symlinked `/compat`. A rootjail symlink such as `/usr/local` still makes host `chflags` flag host directories (my comment below). |
| 3 | the paste check above | open, #14 |
| 4 | host `xrdb` read the jail's `~/.Xresources` | fixed in 2f23ecd |
| 5 | `exec.created` wrote the jail's `resolvconf.conf` from the host | fixed in e1a07c9 |
| 6 | VM zvols are mounted `rw` without `nosuid,noexec` | unchanged, hardening only |

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
