### Qubes OS release

R4.3 (`qubes-gui-daemon` 4.3.20-1)

### Brief summary

The GUI daemon aborts when a cardinal property on its command line lists an empty value. A long list such as `c:1,...,1000` makes it abort too, inside `malloc`. `qvm-start-daemon` passes no cardinal property, so normal use hits neither problem. Only the interface qube (dom0 by default) builds that command line, so this isn't a security issue.

### Steps to reproduce

In a dom0 terminal, start the GUI daemon in the foreground for an unused domain ID (9999 here):

1. With an empty value:

   ```sh
   /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,,2"
   ```

2. With 1000 values:

   ```sh
   /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:$(seq -s, 1 1000)"
   ```

### Expected behavior

In step 1, the daemon should exit with an error about the empty value. In step 2, it should read the list and exit with `Failed to connect to gui-agent`, as it does with `c:1,2,3`.

### Actual behavior

Both commands abort with exit status 134. Step 1 fails an assertion in the parser:

```text
qubes-guid: xside.c:4421: parse_cmdline_prop: Assertion `i == nelements' failed.
```

Step 2 fails one inside `malloc`:

```text
Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed: (old_top == initial_top (av) && old_size == 0) || ((unsigned long) (old_size) >= MINSIZE && prev_inuse (old_top) && ((unsigned long) old_end & (pagesize - 1)) == 0)
```

### Additional information

The parser counts the values by their commas but skips empty values when it reads them, so the two counts differ. It also reserves 4 bytes per value but stores each value as an 8-byte `long` ([code at v4.3.20](https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L4397-L4421)).

Fix: QubesOS/qubes-gui-daemon#191, with the before and after runs.

<details><summary>Stock qubes-gui-daemon 4.3.20 in dom0: both steps and a three-value list, run from a script as the desktop user</summary>

```text
$ rpm -q qubes-gui-daemon
qubes-gui-daemon-4.3.20-1.fc41.x86_64
exit status: 0
$ /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,,2"
work area 0 31 1280 769
qubes-guid: xside.c:4421: parse_cmdline_prop: Assertion `i == nelements' failed.
/tmp/guid-test.sh: line 2: 90959 Aborted                 (core dumped) bash -c "$1"
exit status: 134
$ /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:1,2,3"
work area 0 31 1280 769
Icon size: 128x128
domain dead
Failed to connect to gui-agent
exit status: 1
$ /usr/bin/qubes-guid -f -d 9999 -N test -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -p "_TEST=c:$(seq -s, 1 1000)"
work area 0 31 1280 769
Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed: (old_top == initial_top (av) && old_size == 0) || ((unsigned long) (old_size) >= MINSIZE && prev_inuse (old_top) && ((unsigned long) old_end & (pagesize - 1)) == 0)
/tmp/guid-test.sh: line 2: 90970 Aborted                 (core dumped) bash -c "$1"
exit status: 134
```

Raw log: [run.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11330__stock-4.3.20/run.txt)

</details>

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5 (title first written by Gemini 4 Argon).

Written with AI assistance.
