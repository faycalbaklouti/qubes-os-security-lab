### Qubes OS release

R4.3 (`qubes-gui-daemon-4.3.20-1.fc41`)

### Brief summary

A qube's windows disappear when the desktop properties that the window manager keeps in dom0 are inconsistent. The GUI daemon of the qube exits when `_NET_CURRENT_DESKTOP` points past the end of `_NET_WORKAREA`. Every running GUI daemon reads these properties, so I expect all of them to exit. I set the properties by hand: xfwm4 4.18 didn't produce this state itself, and I don't know which window managers do.

### Steps to reproduce

Use a test machine, because I expect the windows of every running qube to close. With a window of a test qube open, run in dom0:

1. `xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768`
2. `xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2`

### Expected behavior

The window stays and the GUI daemon keeps running.

### Actual behavior

The window disappears. The GUI daemon exits with status 1 after this X error:

```text
ErrorHandler: BadValue (integer parameter out of range for operation)
                 Major opcode: 20 (X_GetProperty)
                 Minor opcode: 0
                 Value:        0x8
                 Failed serial number:  1018
                 Current serial number: 1018
qubes-guid exit status: 1
```

### Additional information

QubesOS/qubes-gui-daemon#196 fixes this. It explains the cause and shows before and after runs.

I ran this on the real dom0 screen of Qubes OS 4.3.2. In that run I paused the GUI daemons of the other qubes while the properties were wrong, so only the one of the test qube saw them. The [record of the run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1629f915500b7561a6b5d68c2b72567a628cf0f8/proofs/QubesOS__qubes-issues__11356/README.md) has screen captures.

<details><summary>Trace: shipped qubes-guid 4.3.20 on the dom0 screen, before and after the two xprop commands</summary>

Excerpt of the log linked below. I replaced the names of the test qube and of the capture folder with neutral ones.

```text
{{FOLD}}
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1629f915500b7561a6b5d68c2b72567a628cf0f8/proofs/QubesOS__qubes-issues__11356/run11356.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2.

Written with AI assistance.
