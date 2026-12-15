### Qubes OS release

R4.3 (`qubes-gui-daemon-4.3.18-1.fc41` installed, `qubes-gui-daemon-4.3.20-1.fc41` from current-testing)

### Brief summary

A malicious qube that controls its GUI agent can cover the qube name and most of the colored frame that dom0 draws around one of its windows. This works with the default GUI settings on the default Xfce desktop. The qube could then draw a title bar that names another qube, but a thin band in its own color stays visible at the top.

I reproduced this on Qubes OS 4.3.2 in 5 of 5 tries with 4.3.18 and with 4.3.20. For that, I started the GUI daemon by hand and replaced the GUI agent with a test program that ran as root in the qube. I didn't draw a fake title bar, and I didn't test an unmodified application behind the stock agent.

### Steps to reproduce

Use an isolated test system and a throwaway qube without network. The [reproducer](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/d99ad3fbd31c8735d513987f80ec8c77890721b6/reproducers/trace42-gui-p401) has the test program, the dom0 script and the build steps. Build the program as section 1 of its README says, and run the dom0 script as in section 2. The program replaces the GUI agent and does the following:

1. Shows a normal 400x300 window and minimizes it with a window-flags message. xfwm4 keeps the minimized window in its frame.
2. Sends an unmap message.
3. Sends three messages in one write: map without override-redirect, unmap, and map with override-redirect.
4. Sends two configure messages for position 0,0, the first with size 400x300 and the second with 600x450.

### Expected behavior

The qube name and the colored frame stay visible.

### Actual behavior

The window is override-redirect and still inside the xfwm4 frame. It covers the qube name and the frame on the left, right and bottom. Only a thin band at the top keeps the qube's color.

Full dom0 screen, installed 4.3.18:

| Normal window | After step 4 |
|---|---|
| ![Green test window in its red frame, with the qube name in the title bar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-shots/run1-stock-v4318-t0-0-normal.png) | ![Green window over the title text and three sides of the frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-shots/run1-stock-v4318-t0-C-600x450.png) |

### Additional information

QubesOS/qubes-gui-daemon#193 is the proposed fix. Its test starts the GUI daemon the normal way, through `qvm-start-daemon`, and compares `main` with the fix.

Workaround: `qvm-features <qube> gui-override-redirect disabled`. With this setting, the window stayed managed in 5 of 5 tries. In that run, I set the feature first, and then `qvm-start-daemon` started the installed 4.3.18 daemon.

This is a different bug from [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt). 4.3.20 fixes QSB-128, but this problem remains.

I didn't test other desktops.

<details><summary>Trace: unpatched 4.3.18 and 4.3.20 and the workaround, on the dom0 screen</summary>

Excerpt of the trace linked below: the version lines, then three of its five runs. The other two runs test patched builds. I replaced the name of the test qube with `test-qube`.

```text
{{FOLD}}
```

Full trace: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2.

Written with AI assistance.
