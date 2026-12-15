# Responses, council T11050-UNLOCK-reply round 2 (the comment)

Three valid critiques: GPT 6.3 Astra (no blocking points, ready after the non-blocking changes), Gemini 4 Neon
(1 blocking point), Gemini 4 Carbon (ready). Comment diff measured in visible words: 113 before, about 140 after,
because the blocking point adds the suspend trigger.

## Blocking
1. The comment doesn't say how suspend was started, so a maintainer may assume the Xfce Suspend menu item or
   the lid path was tested (Gemini 4 Neon). Accepted: the test sentence now ends "with each suspend started by
   `systemctl suspend`". It matters here: the menu's Suspend goes through the Xfce session, and the power
   manager's lock-screen-suspend-hibernate setting is on, so that path can add its own lock request. The
   limitation clause stays one clause (no lid switch or real GPU).

## Non-blocking
2. "it" in "So I couldn't reproduce it" has no noun antecedent (all three critics). Accepted: "So I couldn't
   reproduce the double prompt or the flashing in that virtual machine, though it has no lid switch or real
   GPU." The new "it" points at "that virtual machine" in the same sentence, which also replaces the distant
   "that setup" (Gemini 4 Carbon).
3. "Unlocking ... went straight back to the desktop" pairs the act of unlocking with the return to the desktop
   (Gemini 4 Neon). Accepted: "Each unlock took one passphrase, and the session then went straight back to the
   desktop."
4. Frames taken three times a second can't exclude a flash between frames (GPT 6.3 Astra). Accepted: the claim
   is now about the screenshots: "Screenshots taken about three times a second showed no switching between the
   lightdm greeter and the xfce4-screensaver lock screen."
5. "the lock screens" is used before the two are named (Gemini 4 Carbon). Accepted: the sentence in point 4
   names both.
6. "always" overstates against the proof page's "each valid run" (Gemini 4 Carbon). Accepted: removed. "Each
   unlock took one passphrase" holds for every unlock in the table, the two left-out runs included (stock-b2
   never locked before the menu closed, and its delayed lock took one passphrase in stock-d2).
7. Mixed list of menu labels and actions (Gemini 4 Neon). Accepted: the four cases are now parallel gerunds:
   "locking the screen from the user menu, locking it and then suspending, suspending from the unlocked desktop,
   and using Switch User".
8. Keep the opening, the single reply, the setup wording, the one proof link and the last-line disclosure
   (GPT 6.3 Astra, Gemini 4 Carbon). Kept.
9. The style checker's two INFO flags are false positives (GPT 6.3 Astra). Agreed; no change.
10. PROOF_URL must become the README permalink and the checker must run again after that (Gemini 4 Carbon).
    Accepted: in the queue item's notes for the judge.
