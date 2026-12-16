A compromised qube can get a qrexec call approved without the user seeing the confirmation prompt. Its override-redirect popup stays on top of the dom0 prompt while the prompt has the keyboard focus, so the user's next Enter approves the preselected target. I reproduced it on stock R4.3.

This works only for `ask` rules with `default_target=` for a call the qube can make. The user also has to press Enter at least a second after the prompt took focus, without typing anything else first. qvm-copy and qvm-open-in-vm ask without a preselected target by default, so Enter does nothing there. But installs with sys-usb have `qubes.InputMouse * sys-usb dom0 ask default_target=dom0`, and sys-usb can start that call at any time. Approving it lets sys-usb send mouse events to dom0. The popup still shows the sys-usb border colour, which a user rarely sees.

I tested it with Xfce and the rule `qubes.Filecopy * untrusted-test @default ask default_target=vault-test`. In 10 of 10 trials the prompt was fully covered and still focused at the Enter press, and Enter approved the copy. KDE Plasma on X11 behaves the same when KWin gives the prompt the focus. In my test it did so for the first prompt after the policy agent started, and for a second prompt right after the user approved the first one in view. Enter approved the covered prompt in all 10 such trials. When KWin only marked the prompt as demanding attention, Enter approved none of 5. [The proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__6768-prompt-under-qube-popup/README.md) has the logs, full-screen captures and test scripts.

`qvm-features <qube> gui-override-redirect disabled` and a restart of the qube avoid it. In the same test the prompt was never covered in 10 trials. That qube's menus and tooltips then open as normal windows.

The plan above could live in qubes-guid, next to the screen locker check. But that check runs only when a popup is mapped. Both xfwm4 and KWin put a newly mapped keep-above window below a popup that is already shown, so qubes-guid would have to restack when the prompt appears. A qube with root can probably stop that, because qubes-guid reads each message body with a blocking read and half a message stalls it. I found that by reading the source and haven't tested it.

Instead, qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt. This doesn't depend on the qube's qubes-guid, but it needs X stacking queries in the agent, covers only the confirmation prompts and leaves the prompt hidden. Both designs would act at the X level, so they probably wouldn't depend on the window manager. I tested neither.

Which layer would you want this in: qubes-guid, the policy agent, or somewhere else, such as the window manager?

<details><summary>Test runs (stock R4.3, Xfce)</summary>

dom0 packages: qubes-gui-daemon-4.3.20-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41, xfwm4-4.18.0-4.fc41. The popup was shown before the call or right after the prompt took focus, and the checker pressed Enter 1.4 s after the prompt took focus.

| Setting | Popup shown | Prompt fully covered at Enter | Prompt focused at Enter | Copy approved |
|---|---|---|---|---|
| stock | before the call | 5 of 5 | 5 of 5 | 5 of 5 |
| stock | after the prompt took focus | 5 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | before the call | 0 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | after the prompt took focus | 0 of 5 | 0 of 5 | 0 of 5 |

```
stock/before-1: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-2: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-3: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-4: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-5: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-1: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-2: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-3: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-4: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-5: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-1: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-2: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-3: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-4: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-5: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/after-1: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-2: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-3: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-4: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-5: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
```

</details>

Written with AI assistance (finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, design analysis by Claude Fable 5.2 and Claude Opus 5.5, tests by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).
