### Qubes OS release

R4.3, qubes-gui-daemon-4.3.20-1.fc41 (4.3.18-1 fails the same assertion).

### Brief summary

qubes-guid aborts before showing any qube window when a `-p NAME=c:...` cardinal list has an empty element or 1000 values. This isn't a security issue: only a dom0 user or script supplies these values.

### Steps to reproduce

Run as the desktop user in dom0. Domain ID 9999 is unused. `-f` keeps the daemon in the foreground.

1. `/usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,,2"`
2. `/usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:$(seq -s, 1 1000)"`

### Expected behavior

The daemon rejects the empty element with an error message and reads all 1000 values.

### Actual behavior

Both commands abort with exit status 134. The first fails the `i == nelements` assertion, the second a glibc malloc assertion.

### Additional information

The parser counts commas, but strtok() skips empty elements, so the count check fails. It allocates 4 bytes per value but stores each as an 8-byte long ([xside.c#L4398-L4421](https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L4398-L4421)).

With QubesOS/qubes-gui-daemon#191, the daemon sets all 1000 values and rejects the empty element with exit status 1 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-gui-daemon__191/README.md)).

<details><summary>Stock qubes-gui-daemon 4.3.20 in dom0</summary>

```
$ /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,,2"
work area 0 31 1280 769
qubes-guid: xside.c:4421: parse_cmdline_prop: Assertion `i == nelements' failed.
exit status: 134
$ /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:$(seq -s, 1 1000)"
work area 0 31 1280 769
Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed: (old_top == initial_top (av) && old_size == 0) || ((unsigned long) (old_size) >= MINSIZE && prev_inuse (old_top) && ((unsigned long) old_end & (pagesize - 1)) == 0)
exit status: 134
```

</details>

Full output and three-value control: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-issues__11330__stock-4.3.20/README.md

Written with AI assistance: an AI found the bug, ran the commands and wrote this text, but no person re-ran them.
