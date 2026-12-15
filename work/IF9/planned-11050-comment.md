I could reproduce this on R4.3.2, in a nested test lab with `systemctl suspend`. Two programs lock the screen for sleep: `xfce4-settings-qubes` autostarts `xss-lock xflock4`, and xfce4-screensaver already listens to logind itself and takes its own sleep inhibitor. Both show up in `systemd-inhibit --list`:

```
xfce4-screensaver   1000 user 26418 xfce4-screensav sleep   Locking screen before sleep   delay
xss-lock            1000 user 26412 xss-lock        sleep   Lock screen first             delay
```

xss-lock runs `xflock4` before every suspend, so turning off "Lock screen with system sleep" in the screensaver preferences has no effect. With that option off:

| Session | Screen after resume |
|---|---|
| stock (xss-lock running) | locked |
| xss-lock stopped | not locked |
| xss-lock stopped, option back on (the default) | locked by xfce4-screensaver itself |

So on R4.3, xss-lock only adds a second lock that ignores the setting. Dropping the `xfce4-xss-lock.desktop` autostart (and `Requires: xss-lock`) from `xfce4-settings-qubes` should fix it. I haven't tested a system that still uses xscreensaver; Fedora 41's xscreensaver ships `xscreensaver-systemd`, which should handle lock-on-sleep there. I can open a PR for that if it's the direction you want.

Logs and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/830852a0ddd6dce2b8d2826255be9680d56315d3/proofs/QubesOS__qubes-issues__11050-xss-lock-sleep/README.md

Written with AI assistance.
