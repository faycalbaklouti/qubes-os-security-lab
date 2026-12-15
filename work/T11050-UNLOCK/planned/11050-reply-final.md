I misread the report: my test above only checked whether the screen locks on sleep.

I couldn't reproduce the double prompt or the flashing on Qubes OS 4.3.2 with the default desktop settings. It ran in a QEMU/KVM virtual machine, which has no lid switch or real GPU. I tested four cases, each with `xss-lock` running and with it stopped. The cases were locking the screen from the user menu, locking it and then suspending, suspending from the unlocked desktop, and using Switch User. I started each suspend with `systemctl suspend`. Unlocking asked for the passphrase once each time, and the session then went straight back to the desktop. After Switch User, logging in at the lightdm greeter also unlocked xfce4-screensaver. I took screenshots about three times a second after each passphrase entry and each resume, and none showed a switch between the two lock screens.

Logs and screenshots: PROOF_URL

Written with AI assistance (tests by Claude Fable 5.1 and Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
