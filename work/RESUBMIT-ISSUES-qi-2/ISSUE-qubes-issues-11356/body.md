### Qubes OS release

R4.3 (`qubes-gui-daemon-4.3.20-1.fc41`)

### Brief summary

A qube's windows disappear if the current desktop in dom0 points past the end of the work area list, because the GUI daemon for that qube exits. I don't know of a window manager that leaves these two root-window properties in this state on its own.

### Steps to reproduce

Use a test machine. The commands change properties of the whole dom0 display, and other qubes' windows may disappear too. In dom0:

1. Open a window from a test qube.
2. Note the current values: `xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP`
3. Set the work area list to one desktop: `xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768`
4. Set the current desktop to the third desktop: `xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2`

Afterwards, set both properties back to the noted values. `xprop -set` takes the numbers separated by commas, without spaces.

### Expected behavior

The window stays open, and the GUI daemon keeps running.

### Actual behavior

The window disappears. The GUI daemon exits with status 1. It writes this to standard error:

```text
ErrorHandler: BadValue (integer parameter out of range for operation)
                 Major opcode: 20 (X_GetProperty)
                 Minor opcode: 0
                 Value:        0x8
                 Failed serial number:  1018
                 Current serial number: 1018
```

### Additional information

QubesOS/qubes-gui-daemon#196 is the proposed fix and explains the cause.

I ran the steps from a script, with the shipped package on the dom0 screen of Qubes OS 4.3.2. The script ran the test qube's GUI daemon in the foreground (`-f`), captured its standard error and printed its exit status. It paused the other qubes' GUI daemons before changing the properties and resumed them after restoring both values. I expect those daemons to exit too when they aren't paused, but I didn't test that. The [proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/1629f915500b7561a6b5d68c2b72567a628cf0f8/proofs/QubesOS__qubes-issues__11356) has the setup notes, the screen captures and the full log.

<details><summary>Trace: shipped qubes-guid 4.3.20 on the dom0 screen, before and after the two xprop commands</summary>

Excerpt of the log linked below: the run with the shipped package. I replaced the name of the test qube with `test-qube` and the capture folder with `/var/tmp/out/`. The script ran steps 3 and 4 right after each other.

```text
== 12:39:56 arm stock-4.3.20: /usr/bin/qubes-guid sha256=dbc928611de9af1a
12:39:59 launching as user: /usr/bin/qubes-guid -N test-qube -c 0x73d216 -i /usr/share/icons/hicolor/128x128/devices/appvm-green.png -l 4 -q -C /var/run/qubes/guid-conf.1366 -d 1366 -f
_NET_WORKAREA(CARDINAL) = 0, 31, 1024, 737, 0, 31, 1024, 737, 0, 31, 1024, 737, 0, 31, 1024, 737
_NET_CURRENT_DESKTOP(CARDINAL) = 0
_NET_NUMBER_OF_DESKTOPS(CARDINAL) = 4
shot /var/tmp/out/stock-4.3.20-1-before.png 1024x768
12:40:12 qubes-guid of test-qube: pid 1107312
12:40:12 pausing the other qubes' qubes-guid (SIGSTOP): 380272 397641 482773 778221 792503 828391 981553 1031439 1031673 1065823 1066297 1067325 1098314 
12:40:12 $ xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768
12:40:12 $ xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2
_NET_WORKAREA(CARDINAL) = 0, 0, 1024, 768
_NET_CURRENT_DESKTOP(CARDINAL) = 2
12:40:16 RESULT stock-4.3.20: qubes-guid of test-qube is gone
12:40:16 restoring _NET_CURRENT_DESKTOP=0 and _NET_WORKAREA=0,31,1024,737,0,31,1024,737,0,31,1024,737,0,31,1024,737
_NET_WORKAREA(CARDINAL) = 0, 31, 1024, 737, 0, 31, 1024, 737, 0, 31, 1024, 737, 0, 31, 1024, 737
_NET_CURRENT_DESKTOP(CARDINAL) = 0
12:40:18 resumed the other qubes' qubes-guid
shot /var/tmp/out/stock-4.3.20-2-after.png 1024x768
12:40:21 qubes-guid processes of test-qube now: none
-- guid stderr (stock-4.3.20):
Icon size: 128x128
ErrorHandler: BadValue (integer parameter out of range for operation)
                 Major opcode: 20 (X_GetProperty)
                 Minor opcode: 0
                 Value:        0x8
                 Failed serial number:  1018
                 Current serial number: 1018
qubes-guid exit status: 1
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1629f915500b7561a6b5d68c2b72567a628cf0f8/proofs/QubesOS__qubes-issues__11356/run11356.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
