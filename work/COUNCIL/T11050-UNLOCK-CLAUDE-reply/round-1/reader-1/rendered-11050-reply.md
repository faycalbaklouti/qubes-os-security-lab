My earlier test checked locking on sleep, not unlocking.

I tested unlocking in a QEMU/KVM virtual machine running Qubes OS 4.3.2 with default desktop settings. It has no lid switch, so I started each suspend with `systemctl suspend`. With xss-lock running and stopped, I tested unlocking after Lock Screen, after Lock Screen followed by suspend, and after suspending from an unlocked desktop. I also tested logging in at the lightdm greeter after Switch User. All 28 counted runs asked for the passphrase exactly once, at the xfce4-screensaver dialog or, after Switch User, at the greeter. Frames taken three times a second after passphrase entries and resumes showed no switch between the two lock screens. Stopping xss-lock changed nothing.

I couldn't reproduce either symptom here. I didn't test a physical lid switch, a real GPU or the reporter's settings. I didn't find a cause, so I'm not proposing a change.

Logs and frame labels: PROOF_URL

Written with AI assistance (tests by Claude Fable 5.1 and Opus 5.5, text by Claude Fable 5.1 edited by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
