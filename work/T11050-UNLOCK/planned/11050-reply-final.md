I misread the report: my test above only checked whether the screen locks on sleep.

I've now tested unlocking on a default Qubes OS 4.3.2 install in a QEMU/KVM virtual machine. I tried Lock Screen, Lock Screen followed by suspend, suspend from the unlocked desktop, and Switch User, each with `xss-lock` running and with it stopped. Unlocking always took one passphrase and went straight back to the desktop, without switching between the lock screens. After Switch User, logging in at the greeter also unlocked the screensaver. So I couldn't reproduce it, though that setup has no lid switch or real GPU. Logs and screenshots: PROOF_URL

Written with AI assistance (tests by Claude Fable 5.1 and Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
