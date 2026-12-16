qubes-guid aborts on a -p cardinal list with an empty element or a long list [bug:low]

### Qubes OS release

R4.3, qubes-gui-daemon-4.3.20-1.fc41 (4.3.18-1 fails the same assertion).

### Brief summary

qubes-guid aborts with exit status 134 when a `-p NAME=c:...` cardinal list has an empty element or 1000 values. The daemon exits before it shows any window of the qube. This is not a security issue, because only a dom0 user or script supplies these values.

### Steps to reproduce

Run these in dom0 as the desktop user. 9999 is a domain ID no qube uses, and `-f` keeps the daemon in the foreground.

1. `/usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,,2"`
2. `/usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:$(seq -s, 1 1000)"`

### Expected behavior

The empty element is rejected with an error message, and the 1000 values are read.

### Actual behavior

Both commands abort with exit status 134. The first fails the `i == nelements` assertion, and the second fails a glibc malloc assertion.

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

The full output, with a three-value control, is on the proof page: PROOF_URL

### Additional information

The parser counts commas, but strtok() skips empty elements, so the count check fails. It also allocates 4 bytes per value while it stores each value as an 8-byte long ([xside.c#L4398-L4421](https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L4398-L4421)). The glibc assertion only shows the abort, and the memory analysis is in the PR.

QubesOS/qubes-gui-daemon#191 fixes both cases. With it, all 1000 values are set, and the empty element is refused with exit status 1 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-gui-daemon__191/README.md)).

An AI found this bug, ran the commands on Qubes OS 4.3.2 and wrote this text. A person did not re-run the steps by hand.
