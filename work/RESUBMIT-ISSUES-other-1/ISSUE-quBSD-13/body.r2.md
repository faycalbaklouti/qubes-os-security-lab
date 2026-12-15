An app in an untrusted jail can read text copied in another jail without the user pasting it. The optional `xephyr-xclip` daemon is the clipboard boundary between the jails' Xephyr nests, and its [spec](https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip-spec.md?plain=1#L123) says its host-side key check keeps a focused jail from taking the clipboard without a real paste. After Ctrl has been pressed once, a plain `v` typed into the jail's window passes that check, and after Shift, a plain `Insert` does. An app there then only has to ask for CLIPBOARD within 50 ms of that key, for example while the user types a word with a v in it. The copy has to be less than 20 seconds old. This affects only setups that run the daemon: the installer doesn't build it, and its header says to add it to xinitrc by hand. I showed it on FreeBSD 14.5 with Xvfb as the host display, two Xephyr nests and `xdotool`. After Ctrl was pressed and released, a plain `v` let the second nest read the text copied in the first, in 3 of 3 runs.

Key release sets the Ctrl and Shift flags to 1 instead of 0 ([lines 769-773](https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip.c#L769-L773)), so the daemon treats both keys as held from their first press on. #14 sets them to 0 and has the test results.

On `main` at 54b18b3, the six problems from the original report (7e92efc) stand as follows:

| # | Problem | State |
|---|---|---|
| 1 | `qb-cmd` passed the jail's login shell to host-root `eval` | fixed in b934f99 and ead4e21 |
| 2 | jail `/compat` names reached host-root `eval` | fixed in ff1a077 and d2f7fdf, except host `chflags` through a rootjail symlink such as `/usr/local` (my comment below) |
| 3 | the paste check above | open, #14 |
| 4 | host `xrdb` read the jail's `~/.Xresources` | fixed in 2f23ecd |
| 5 | `exec.created` wrote the jail's `resolvconf.conf` from the host | fixed in e1a07c9 |
| 6 | VM zvols are mounted `rw` without `nosuid,noexec` | unchanged, hardening only |

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
