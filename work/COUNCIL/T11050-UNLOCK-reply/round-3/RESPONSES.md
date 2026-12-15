# Responses, council T11050-UNLOCK-reply round 3 (the comment)

RESULT: clean (3 valid critiques, 0 blocking points): GPT 6.3 Astra and Gemini 4 Neon "ready after the
non-blocking changes", Gemini 4 Carbon "ready". Two non-blocking points concern claims that go beyond the proof
page, so the text is revised and round 4 runs on the exact new text.

1. Give the result before the method (GPT 6.3 Astra, Gemini 4 Neon). Accepted: the second paragraph now opens
   "I couldn't reproduce the double prompt or the flashing on Qubes OS 4.3.2 with the default desktop settings",
   and the repeated conclusion at the end is gone.
2. "a default Qubes OS 4.3.2 install" claims more than default settings; the test had a trace wrapper in place
   (GPT 6.3 Astra). Accepted: "with the default desktop settings". The setup moves to its own sentence: "It ran
   in a QEMU/KVM virtual machine, which has no lid switch or real GPU."
3. The screenshot claim isn't scoped to when frames were taken, and its subject is heavy (Gemini 4 Neon).
   Accepted: "I took screenshots about three times a second after each passphrase entry and each resume, and
   none showed a switch between the two lock screens."
4. The proof link should stand on its own line (Gemini 4 Neon). Accepted: "Logs and screenshots: PROOF_URL" is
   its own paragraph.
5. Keep the prompt observations together: move the Switch User detail next to the passphrase result, naming
   both lock screens (Gemini 4 Neon). Accepted: "After Switch User, logging in at the lightdm greeter also
   unlocked xfce4-screensaver." now follows the passphrase sentence, so "the two lock screens" in the screenshot
   sentence points back to both.
6. "Each unlock took one passphrase" reads like two different passphrases (Gemini 4 Neon). Accepted: "Unlocking
   asked for the passphrase once each time".
7. PROOF_URL must become the README permalink and the checker must run again (GPT 6.3 Astra, Gemini 4 Carbon).
   Accepted: in the queue item's notes for the judge.
8. RESPONSES round 2 item 1 describes a trailing phrase while the text has a separate sentence (Gemini 4
   Carbon). Noted: the separate sentence "I started each suspend with `systemctl suspend`." replaced the phrase
   after the style checker flagged the long sentence; Carbon prefers it, and it stays.
9. Keep the opening, the four cases with both xss-lock states, the suspend trigger, the one link, the
   disclosure, and leave mechanisms and the menu run on the proof page (all three critics). Kept.
10. After these edits the style checker flagged the four-case sentence as too long (S6), so it is split:
    "I tested four cases, each with `xss-lock` running and with it stopped. The cases were locking the screen
    from the user menu, locking it and then suspending, suspending from the unlocked desktop, and using Switch
    User." The round 4 text passes the checker with 0 failures and 0 warnings.
