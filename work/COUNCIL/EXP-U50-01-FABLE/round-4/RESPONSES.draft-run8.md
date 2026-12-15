# Round 4 responses (plan for option C)

Written by anthropic/claude-opus-5-5 (some turns on its ai-gateway route) on 15 Dec 2026, lane run 8.

Both valid critics chose C (gpt-6.3-astra, gemini-4-neon). gemini-4-carbon timed out after 900 s and gave no answer. No point is rejected, so no arbiter round is needed on the plan. Every point below changes the plan, the reproduction or the comment. The text round that follows judges the result.

## openai/gpt-6.3-astra

Blocking:
1. P presented as proven ("It holds whatever the qube's daemon does"). Accepted. P is now a design option with its cost, untested: the policy agent would treat a covered prompt like an unfocused one and restart its one-second wait, which needs it to follow X stacking changes while the prompt is shown. It wouldn't make the prompt visible.
2. Results attributed to the wrong tests. Accepted. The finder's 20/20 covers Xfce 10/10 (with the shipped Whonix `qubes.OpenURL` rule), i3 3/3, AwesomeWM 3/3 and a VNC GUI domain 4/4; the verifier's stacking runs used a plain dom0 window, not a prompt; the KDE denial result came from a focus check with plain GTK dialogs. The comment's verification sentence now rests on a fresh run with a real prompt on stock packages, and the other results go into the proof with their own setups. The comment names the test rule (a `qubes.Filecopy` rule with a preselected target) apart from the shipped rules, and doesn't claim mouse control was shown.
3. Workaround claim beyond the evidence. Accepted. The fresh run has a workaround arm with a real prompt and reports visibility, focus and the outcome of Enter separately. "Cheap for sys-usb" is gone; the trade-off sentence says menus and tooltips of that qube open as normal windows.

Non-blocking:
4. "A window of one qube decides an answer in dom0". Accepted; the sentence is gone.
5. "The prompts most users see". Accepted; replaced by "the default `qubes.Filecopy` rule has no preselected target".
6. "DemiMarie's plan on #6768". Accepted; G is a narrower version of the proposal on #6768 (only the active keep-above window).
7. #1166 and qrexec#232 misused. Accepted; both citations are removed. Keeping Enter is my own reason (keyboard use), not a quote.
8. "GUI domain". Accepted by leaving it out: only dom0 was tested in the fresh run.
9. Evidence placement and disclosure. Accepted: grounds, one observed result with the proof link, the workaround, the two design limits and one question visible; one fold; KDE with its focus qualification; no host names or KSM in the comment, KSM state in the proof; parenthesised model disclosure last.
10. Priority. Accepted; `[sec:mid]` stays in the queue item, no tag on the comment.

## ai-gateway/gemini/gemini-4-neon

Blocking:
1. P described two ways. Accepted, as astra 1: the continuous form (the wait restarts while covered) is the one named, and the comment says it covers only the prompts built on the qrexec confirmation window, not the menus #6768 also covers.
2. #1166 quote and #232 citation. Accepted, as astra 7.
3. KDE count and stall limit tiers. Accepted. In the proof: 10/10 approvals when KWin focused the prompt (first prompt after the agent starts, and a second prompt right after the user answered the first), 0/5 when KWin kept focus on the qube; the denial case (Escape, Cancel, close button) comes from the GTK focus check, not from approvals. The comment marks the daemon stall as found by reading the source and not tested.
4. Attacker definition and limits. Accepted. Attacker: a compromised qube that can show windows (it needs no window open beforehand). Limits in the comment: Enter at least one second after the prompt took focus, with no other key typed first; the popup carries the qube's coloured border, which is unexpected from sys-usb. The single-target rule of the device-attach prompt stays in the proof, since it wasn't run.
5. Qube names, restart, boot_id, screen saver. Partly accepted. The qubes are named `untrusted-test` and `vault-test`: role names, not default qube names, and the script stops if either exists. Pixel captures can't be rewritten later, so role names are what makes them publishable; SWAP.log records them under this lane. The workaround arm restarts the qube after setting the feature and prints the daemon's `override_redirect = "disabled"` line. boot_id and KSM state open every stage; the screen saver is recorded, turned off, kept off and restored.

Non-blocking:
6. Screen-locker analogy. Accepted; one sentence says why it doesn't carry over: the prompt is a managed window that xfwm4 and KWin place under a popup already shown, so the daemon has to react afterwards.
7. Screenshot placement. Accepted; the before/after pair goes into the proof folder, linked from the comment; the fold sits before the disclosure line.
8. Test rule versus shipped rules; SWAP.log. Accepted for the first part: the sys-usb rule is cited from the Salt state, since neither test host has sys-usb. SWAP.log stays because the run creates qubes and a policy file.
9. KWin focus-stealing level High. Accepted; in the proof README as a KDE-only mitigation.
10-14. Prose (W11, W12, S6, S11, W9, W10, disclosure). Accepted for the comment.

## Reproduction change after this round

Run 1 on bare metal (13:02 UTC) exposed a checker fault: in 2 of 10 stock trials it kept the id the prompt had before xfwm4 framed it, recorded no coverage and crashed after Enter (both copies were approved). The checker now looks the prompt up again once it has focus. Run 2 repeats both arms with that fix, and the comment cites run 2; run 1 stays in the proof.
