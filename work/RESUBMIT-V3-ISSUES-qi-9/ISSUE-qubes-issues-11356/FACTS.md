Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Minor bug report (Markdown template); kind and priority bug:low):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, the one limitation); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- Title (changed, leads with the visible effect): All windows of a qube disappear when _NET_CURRENT_DESKTOP points past the end of _NET_WORKAREA [bug:low]
- Release line: R4.3.2, qubes-gui-daemon-4.3.20-1.fc41 in dom0.
- No model names in the body. No @mentions. No lab or host names.
- This is a bug, not a security claim: write no security-grounds paragraph.
- Our fix PR QubesOS/qubes-gui-daemon#196 is open and carries the explanation, so the issue stays short and points to it.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the steps on the dom0 screen of Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.

Facts:
- What the user sees: the GUI daemon of a qube (qubes-guid in dom0) exits and all windows of that qube disappear, when the dom0 root window's _NET_CURRENT_DESKTOP points past the end of its _NET_WORKAREA (for example current desktop 2 with a work area for one desktop only).
- Who hits it and when: every running qube's qubes-guid reads these root-window properties whenever they change, so all qubes lose their windows at once. Limitation (keep visible): I set the properties directly with xprop. I don't know of a window manager that produces this state.
- Steps. Say first: Use a test system only. Run these commands in dom0. The windows of every running qube can disappear.
  1. qvm-run test-qube xterm
  2. xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP   (note the values, to restore them)
  3. xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768
  4. xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2
  5. Restore both properties to the values from step 2 with the same xprop -set commands (the numbers without spaces).
- Expected (observation to expect): the xterm stays open.
- Pointer for Additional information (not a guarantee): update_work_area() already handles a work area that is too short by logging "Invalid _NET_WORKAREA property (window manager bug?)" and keeping the old values; this case never reaches that path: https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L526-L536
- Actual (observed, shipped qubes-gui-daemon 4.3.20): qubes-guid logs "ErrorHandler: BadValue" for X_GetProperty and exits with status 1; the xterm disappears.
- Cause permalink (the property is read from offset current_desktop * 4, past its end, so the X server answers BadValue and the error handler exits): https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L508-L511
- Workaround: none tested.
- Affected releases: R4.3, observed with qubes-gui-daemon-4.3.20-1.fc41 (xfwm4 4.18 on the dom0 display).
- Fix: QubesOS/qubes-gui-daemon#196 (open): the property is read from its start, so a short work area reaches the existing "window manager bug?" path. In the same run the daemon built from the PR logged that message and kept the window.
- Proof page (real dom0 display of Qubes OS 4.3.2 on hardware, 12 Dec 2026, with full-screen before and after captures): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-issues__11356/README.md
- Fold summary: qubes-guid 4.3.20 stderr after steps 3 and 4
- Screenshots: not in the issue; the proof page has the full-screen before and after captures.
- Decisive lines for the fold (verbatim, stderr of the shipped qubes-guid 4.3.20 after steps 3 and 4; the exit status line comes from the test's shell):
```
ErrorHandler: BadValue (integer parameter out of range for operation)
                 Major opcode: 20 (X_GetProperty)
                 Minor opcode: 0
                 Value:        0x8
                 Failed serial number:  1018
                 Current serial number: 1018
qubes-guid exit status: 1
```
