You're right, my test above checked whether the screen locks on sleep, not whether it unlocks.

I then tested unlocking on Qubes OS 4.3.2 with the default desktop settings, in a QEMU/KVM virtual machine. It has no lid switch and no real GPU, so I started each suspend with `systemctl suspend`. I ran four scenarios, each with xss-lock running and with it stopped: Lock Screen then unlock, Lock Screen then suspend and unlock, suspend from the unlocked desktop then unlock, and Switch User then log in at the lightdm greeter. All 28 runs asked for the passphrase exactly once, at the xfce4-screensaver dialog or, after Switch User, at the greeter. Frames taken three times a second after passphrase entries and resumes never show a switch between the greeter and the screensaver lock screen. Stopping xss-lock changed nothing.

So the double prompt and the flashing didn't reproduce here. Real hardware with a lid switch and the reporter's own settings aren't covered. I didn't find a cause, so I'm not proposing a change.

Logs and frame labels: PROOF_URL
