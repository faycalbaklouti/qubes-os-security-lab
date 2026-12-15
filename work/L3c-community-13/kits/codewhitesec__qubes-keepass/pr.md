Title: Find the focused window on Xfce

`qubes-keepass-dom0.sh` does nothing on Xfce, the default Qubes desktop (#10). xfwm4 reports `_NET_ACTIVE_WINDOW` with two values, so `get_id` takes the last word and returns `0x0`:

```
$ xprop -root _NET_ACTIVE_WINDOW
_NET_ACTIVE_WINDOW(WINDOW): window id # 0x60000c, 0x0     # xfwm4
_NET_ACTIVE_WINDOW(WINDOW): window id # 0x80000c          # i3
```

The script then reads no `_QUBES_VMNAME` and exits without calling `qvm-run`. This change takes the first window id after `# ` and drops anything after a comma, so both formats work.

Tested on Fedora 41 under Xvfb with real xfwm4 4.18.0 and i3 4.24. A focused xterm had `_QUBES_VMNAME=work` and `_QUBES_LABEL=3` set, and `qvm-check`/`qvm-run` were stubs. Before the change, xfwm4 gave `ID=0x0` and no `qvm-run` call. After it, both window managers run `qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3`. shellcheck shows no new warnings. I haven't tested it in a real dom0 or with the vault side.

Fixes #10

Written with AI assistance.
